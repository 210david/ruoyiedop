package com.ruoyi.mk.service.impl;

import java.math.BigDecimal;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.mk.domain.billing.SupplierPaymentRequest;
import com.ruoyi.mk.mapper.MkSupplierApMapper;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mk.service.IMkSupplierApService;

/**
 * 供应商应付台账 Service 实现
 *
 * @author ruoyi
 */
@Service
public class MkSupplierApServiceImpl implements IMkSupplierApService
{
    @Autowired
    private MkSupplierApMapper apMapper;

    @Autowired
    private IMkNumberRuleService numberRuleService;

    @Override
    public List<Map<String, Object>> balanceList(String supplierName)
    {
        return apMapper.selectApBalanceList(supplierName);
    }

    @Override
    public List<Map<String, Object>> detailBySupplier(Long supplierId)
    {
        return apMapper.selectApDetailBySupplier(supplierId);
    }

    @Override
    public List<Map<String, Object>> paymentList(Long supplierId)
    {
        return apMapper.selectPaymentList(supplierId);
    }

    @Override
    public List<Map<String, Object>> unpaidPurchases(Long supplierId)
    {
        return apMapper.selectUnpaidPurchases(supplierId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> registerPayment(SupplierPaymentRequest request)
    {
        String operName = SecurityUtils.getUsername();
        if (request.getSupplierId() == null || request.getPayAmount() == null
                || request.getPayAmount().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("供应商与付款金额必须有效");
        }
        if (request.getItems() == null || request.getItems().isEmpty())
        {
            throw new ServiceException("请选择要核销的进货单");
        }
        // 核销合计必须等于付款金额
        BigDecimal writeOffTotal = BigDecimal.ZERO;
        for (SupplierPaymentRequest.WriteOffItem it : request.getItems())
        {
            if (it.getApId() == null || it.getWriteOffAmt() == null || it.getWriteOffAmt().compareTo(BigDecimal.ZERO) <= 0)
            {
                throw new ServiceException("核销明细的金额必须有效");
            }
            Map<String, Object> ap = apMapper.selectApById(it.getApId());
            if (ap == null)
            {
                throw new ServiceException("应付记录不存在：ID=" + it.getApId());
            }
            if (!String.valueOf(ap.get("supplierId")).equals(String.valueOf(request.getSupplierId())))
            {
                throw new ServiceException("核销记录与付款供应商不一致");
            }
            writeOffTotal = writeOffTotal.add(it.getWriteOffAmt());
        }
        if (writeOffTotal.compareTo(request.getPayAmount()) != 0)
        {
            throw new ServiceException("核销合计（" + writeOffTotal + "）必须等于付款金额（" + request.getPayAmount() + "）");
        }

        String paymentNo = numberRuleService.generateNumber("pms_payment");
        apMapper.insertPayment(paymentNo, request.getSupplierId(), request.getPayAmount(),
                request.getPayAccount(), request.getRemark(), operName);
        Long paymentId = apMapper.selectPaymentIdByNo(paymentNo);

        for (SupplierPaymentRequest.WriteOffItem it : request.getItems())
        {
            int rows = apMapper.addPaidAmount(it.getApId(), it.getWriteOffAmt());
            if (rows < 1)
            {
                throw new ServiceException("核销失败：应付记录 ID=" + it.getApId() + " 未付金额不足（并发冲突），请刷新重试");
            }
            apMapper.insertPaymentItem(paymentId, it.getApId(), it.getWriteOffAmt());
        }
        // 付款也记入应付流水（负向）
        apMapper.insertAp(request.getSupplierId(), "payment", paymentNo, request.getPayAmount().negate(), "供应商付款", operName);

        Map<String, Object> r = new HashMap<>();
        r.put("paymentNo", paymentNo);
        r.put("payAmount", request.getPayAmount());
        r.put("writeOffCount", request.getItems().size());
        r.put("message", "付款登记成功，已核销 " + request.getItems().size() + " 笔进货应付款");
        return r;
    }
}
