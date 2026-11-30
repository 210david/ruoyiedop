package com.ruoyi.pms.service.impl;

import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.pms.domain.PmsPaymentPlan;
import com.ruoyi.pms.domain.PmsPaymentRecord;
import com.ruoyi.pms.domain.PmsPurchaseOrder;
import com.ruoyi.pms.mapper.PmsPaymentPlanMapper;
import com.ruoyi.pms.mapper.PmsPaymentRecordMapper;
import com.ruoyi.pms.mapper.PmsPurchaseOrderMapper;
import com.ruoyi.pms.service.IPmsPaymentPlanService;

/**
 * 采购应付信息Service业务层处理
 *
 * @author ruoyi
 * @date 2026-11-29
 */
@Service
public class PmsPaymentPlanServiceImpl implements IPmsPaymentPlanService
{
    @Autowired
    private PmsPaymentPlanMapper pmsPaymentPlanMapper;

    @Autowired
    private PmsPaymentRecordMapper pmsPaymentRecordMapper;

    @Autowired
    private PmsPurchaseOrderMapper pmsPurchaseOrderMapper;

    @Override
    public List<PmsPaymentPlan> selectPaymentPlanList(PmsPaymentPlan paymentPlan)
    {
        return pmsPaymentPlanMapper.selectPaymentPlanList(paymentPlan);
    }

    @Override
    public PmsPaymentPlan selectPaymentPlanById(Long planId)
    {
        PmsPaymentPlan plan = pmsPaymentPlanMapper.selectPaymentPlanByPlanId(planId);
        if (plan != null)
        {
            plan.setRecordList(pmsPaymentRecordMapper.selectPaymentRecordByPlanId(planId));
        }
        return plan;
    }

    @Override
    public PmsPaymentPlan selectPaymentPlanByOrderId(Long orderId)
    {
        return pmsPaymentPlanMapper.selectPaymentPlanByOrderId(orderId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertPaymentPlan(PmsPaymentPlan paymentPlan)
    {
        if (paymentPlan.getOrderId() == null)
        {
            throw new ServiceException("请选择关联的采购订单");
        }
        if (paymentPlan.getSupplierId() == null)
        {
            throw new ServiceException("请选择供应商");
        }
        if (paymentPlan.getPlanAmount() == null || paymentPlan.getPlanAmount().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("应付金额必须大于0");
        }
        // 同一采购订单只允许生成一条应付信息
        PmsPaymentPlan exists = pmsPaymentPlanMapper.selectPaymentPlanByOrderId(paymentPlan.getOrderId());
        if (exists != null)
        {
            throw new ServiceException("该采购订单已生成应付信息，请勿重复新增");
        }
        // 从采购订单补充应付信息
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(paymentPlan.getOrderId());
        if (order == null)
        {
            throw new ServiceException("采购订单不存在");
        }
        if (!"3".equals(order.getStatus()) && !"4".equals(order.getStatus()) && !"5".equals(order.getStatus()))
        {
            throw new ServiceException("仅已审批通过（已下单/部分到货/已完成）的采购订单可生成应付");
        }
        if (StringUtils.isEmpty(paymentPlan.getContractNo()))
        {
            paymentPlan.setContractId(order.getContractId());
            paymentPlan.setContractNo(order.getContractNo());
        }
        paymentPlan.setSupplierId(order.getSupplierId());
        paymentPlan.setOrderNo(order.getOrderNo());
        if (paymentPlan.getPlanDate() == null)
        {
            paymentPlan.setPlanDate(order.getOrderDate() != null ? order.getOrderDate() : new Date());
        }
        if (StringUtils.isEmpty(paymentPlan.getProductDetail()))
        {
            paymentPlan.setProductDetail(buildProductDetail(paymentPlan.getOrderId()));
        }
        paymentPlan.setPeriodNo(1);
        paymentPlan.setPaymentStatus("0");
        paymentPlan.setOverdueFlag(paymentPlan.getPlanDate().before(new Date()) ? "1" : "0");
        paymentPlan.setSourceType("order");
        paymentPlan.setSourceNo(order.getOrderNo());
        return pmsPaymentPlanMapper.insertPaymentPlan(paymentPlan);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updatePaymentPlan(PmsPaymentPlan paymentPlan)
    {
        PmsPaymentPlan db = pmsPaymentPlanMapper.selectPaymentPlanByPlanId(paymentPlan.getPlanId());
        if (db == null)
        {
            throw new ServiceException("应付信息不存在");
        }
        // 已付款信息不允许修改应付金额
        if (paymentPlan.getPlanAmount() != null
            && db.getActualAmount() != null && db.getActualAmount().compareTo(BigDecimal.ZERO) > 0
            && paymentPlan.getPlanAmount().compareTo(db.getPlanAmount()) != 0)
        {
            throw new ServiceException("该应付已存在付款记录，不允许修改应付金额");
        }
        return pmsPaymentPlanMapper.updatePaymentPlan(paymentPlan);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePaymentPlanByIds(Long[] planIds)
    {
        for (Long planId : planIds)
        {
            PmsPaymentPlan db = pmsPaymentPlanMapper.selectPaymentPlanByPlanId(planId);
            if (db == null)
            {
                continue;
            }
            List<PmsPaymentRecord> records = pmsPaymentRecordMapper.selectPaymentRecordByPlanId(planId);
            boolean hasConfirmed = records != null && records.stream()
                .anyMatch(r -> "1".equals(r.getConfirmStatus()));
            if (hasConfirmed || (db.getActualAmount() != null && db.getActualAmount().compareTo(BigDecimal.ZERO) > 0))
            {
                throw new ServiceException("应付" + db.getOrderNo() + "已存在确认的付款记录，不允许删除");
            }
            // 删除未确认的付款记录
            if (records != null && !records.isEmpty())
            {
                pmsPaymentRecordMapper.deletePaymentRecordByRecordIds(
                    records.stream().map(PmsPaymentRecord::getRecordId).toArray(Long[]::new));
            }
        }
        return pmsPaymentPlanMapper.deletePaymentPlanByPlanIds(planIds);
    }

    @Override
    public Map<String, Object> selectPaymentStatistics(PmsPaymentPlan paymentPlan)
    {
        return pmsPaymentPlanMapper.selectPaymentPlanStatistics(paymentPlan);
    }

    @Override
    public List<PmsPaymentPlan> selectPayableOrderOptions()
    {
        return pmsPaymentPlanMapper.selectPayableOrderOptions(new PmsPaymentPlan());
    }

    @Override
    public void updatePlanActualAmount(Long planId)
    {
        PmsPaymentPlan plan = pmsPaymentPlanMapper.selectPaymentPlanByPlanId(planId);
        if (plan == null)
        {
            return;
        }
        List<PmsPaymentRecord> records = pmsPaymentRecordMapper.selectPaymentRecordByPlanId(planId);
        BigDecimal actualAmount = BigDecimal.ZERO;
        Date actualDate = null;
        if (records != null)
        {
            for (PmsPaymentRecord r : records)
            {
                if ("1".equals(r.getConfirmStatus()) && r.getThisAmount() != null)
                {
                    actualAmount = actualAmount.add(r.getThisAmount());
                    if (actualDate == null || (r.getPaymentDate() != null && r.getPaymentDate().after(actualDate)))
                    {
                        actualDate = r.getPaymentDate();
                    }
                }
            }
        }
        PmsPaymentPlan update = new PmsPaymentPlan();
        update.setPlanId(planId);
        update.setActualAmount(actualAmount);
        update.setActualDate(actualDate);
        // 状态按「应付净额 = 应付金额 - 退货冲减」判定：退货冲减后已付超出净额视为已结清，
        // 多付部分（actualAmount - 净额）属供应商应退款，不再挂为未付
        BigDecimal baseAmount = plan.getPlanAmount() != null ? plan.getPlanAmount() : BigDecimal.ZERO;
        BigDecimal returnAmt = plan.getReturnAmount() != null ? plan.getReturnAmount() : BigDecimal.ZERO;
        BigDecimal netPayable = baseAmount.subtract(returnAmt).max(BigDecimal.ZERO);
        if (netPayable.compareTo(BigDecimal.ZERO) <= 0)
        {
            // 退货全额冲减：应付清零，无论是否已付都视为已结清
            update.setPaymentStatus("1");
        }
        else if (actualAmount.compareTo(BigDecimal.ZERO) > 0 && actualAmount.compareTo(netPayable) >= 0)
        {
            update.setPaymentStatus("1");
        }
        else if (actualAmount.compareTo(BigDecimal.ZERO) > 0)
        {
            update.setPaymentStatus("3");
        }
        else
        {
            update.setPaymentStatus("0");
        }
        pmsPaymentPlanMapper.updatePaymentPlan(update);
    }

    /** 拼接采购订单商品明细名称 */
    private String buildProductDetail(Long orderId)
    {
        List<com.ruoyi.pms.domain.PmsPurchaseOrderDetail> details =
            pmsPurchaseOrderMapper.selectOrderDetailByOrderId(orderId);
        if (details == null || details.isEmpty())
        {
            return null;
        }
        return details.stream()
            .map(d -> d.getMaterialName())
            .filter(StringUtils::isNotEmpty)
            .distinct()
            .collect(Collectors.joining("、"));
    }
}
