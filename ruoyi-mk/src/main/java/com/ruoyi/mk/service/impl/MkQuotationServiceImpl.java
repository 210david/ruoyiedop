package com.ruoyi.mk.service.impl;

import com.ruoyi.common.annotation.DataScope;
import java.math.BigDecimal;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.mk.domain.MkQuotation;
import com.ruoyi.mk.domain.MkQuotationDetail;
import com.ruoyi.mk.domain.MkOrder;
import com.ruoyi.mk.domain.MkOrderItem;
import com.ruoyi.mk.domain.MkCustomer;
import com.ruoyi.mk.mapper.MkQuotationMapper;
import com.ruoyi.mk.mapper.MkCustomerMapper;
import com.ruoyi.mk.service.IMkQuotationService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mk.service.IMkOrderService;
import com.ruoyi.system.utils.MessageHelper;

/**
 * 报价单 Service实现
 *
 * 状态流转说明：
 * 0=草稿 → 提交 → 1=待审核
 * 1=待审核 → 审核通过 → 2=已审核 / 审核驳回 → 5=已驳回
 * 5=已驳回 → 修改 → 1=待审核
 * 2=已审核 → 转订单 → 3=已转订单
 * 0/1/2 → 作废 → 6=已作废
 *
 * @author ruoyi
 */
@Service
public class MkQuotationServiceImpl implements IMkQuotationService
{
    @Autowired
    private MkQuotationMapper mkQuotationMapper;

    @Autowired
    private MkCustomerMapper mkCustomerMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private IMkOrderService mkOrderService;

    @Autowired
    private MessageHelper messageHelper;

    @Override
    @DataScope(deptAlias = "q", userAlias = "q")
    public List<MkQuotation> selectQuotationList(MkQuotation quotation)
    {
        return mkQuotationMapper.selectQuotationList(quotation);
    }

    @Override
    public MkQuotation selectQuotationById(Long quotationId)
    {
        MkQuotation quotation = mkQuotationMapper.selectQuotationById(quotationId);
        if (quotation != null)
        {
            quotation.setItemList(mkQuotationMapper.selectQuotationItems(quotationId));
        }
        return quotation;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertQuotation(MkQuotation quotation)
    {
        quotation.setDelFlag("0");
        // 归属补全：负责人/部门为空时继承客户负责人，避免单据在数据权限下不可见
        if (quotation.getCustomerId() != null && (quotation.getUserId() == null || quotation.getDeptId() == null))
        {
            MkCustomer owner = mkCustomerMapper.selectCustomerById(quotation.getCustomerId());
            if (owner != null)
            {
                if (quotation.getUserId() == null) { quotation.setUserId(owner.getUserId()); }
                if (quotation.getDeptId() == null) { quotation.setDeptId(owner.getDeptId()); }
            }
        }
        if (quotation.getQuotationStatus() == null)
        {
            quotation.setQuotationStatus("0");
        }
        // 自动生成报价单编号
        if (StringUtils.isEmpty(quotation.getQuotationNo()))
        {
            quotation.setQuotationNo(mkNumberRuleService.generateNumber("quotation"));
        }
        // 计算报价总金额
        quotation.setQuotationAmount(calcTotalAmount(quotation));
        int rows = mkQuotationMapper.insertQuotation(quotation);
        insertItems(quotation);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateQuotation(MkQuotation quotation)
    {
        MkQuotation existing = mkQuotationMapper.selectQuotationById(quotation.getQuotationId());
        if (existing == null)
        {
            throw new ServiceException("报价单不存在");
        }
        if (!"0".equals(existing.getQuotationStatus()) && !"5".equals(existing.getQuotationStatus()))
        {
            throw new ServiceException("只有草稿或已驳回状态的报价单才能修改");
        }
        // 驳回状态修改后重置为待审核，清空审核信息
        if ("5".equals(existing.getQuotationStatus()))
        {
            quotation.setQuotationStatus("1");
            quotation.setAuditBy(null);
            quotation.setAuditTime(null);
            quotation.setAuditOpinion(null);
        }
        // 删除旧明细，重新插入
        mkQuotationMapper.deleteQuotationItemsByQuotationId(quotation.getQuotationId());
        quotation.setQuotationAmount(calcTotalAmount(quotation));
        insertItems(quotation);
        return mkQuotationMapper.updateQuotation(quotation);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteQuotationByIds(Long[] quotationIds)
    {
        for (Long quotationId : quotationIds)
        {
            MkQuotation quotation = mkQuotationMapper.selectQuotationById(quotationId);
            if (quotation != null && "3".equals(quotation.getQuotationStatus()))
            {
                throw new ServiceException("报价单【" + quotation.getQuotationNo() + "】已转订单，不允许删除");
            }
            mkQuotationMapper.deleteQuotationItemsByQuotationId(quotationId);
        }
        return mkQuotationMapper.deleteQuotationByIds(quotationIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int submitQuotation(Long quotationId)
    {
        MkQuotation quotation = mkQuotationMapper.selectQuotationById(quotationId);
        if (quotation == null)
        {
            throw new ServiceException("报价单不存在");
        }
        if (!"0".equals(quotation.getQuotationStatus()) && !"5".equals(quotation.getQuotationStatus()))
        {
            throw new ServiceException("只有草稿或已驳回状态的报价单才能提交");
        }
        MkQuotation update = new MkQuotation();
        update.setQuotationId(quotationId);
        update.setQuotationStatus("1");
        update.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkQuotationMapper.updateQuotation(update);

        // 发送消息：报价单待审核
        String content = "客户：" + (quotation.getCustomerName() != null ? quotation.getCustomerName() : "-")
                + "，金额：￥" + (quotation.getQuotationAmount() != null ? quotation.getQuotationAmount().toPlainString() : "0");
        messageHelper.sendMessage(
            "报价单" + quotation.getQuotationNo() + "待审核",
            content,
            "3",   // 审批消息
            "2",   // 重要
            "mk",
            quotationId,
            "/mk/quotation?id=" + quotationId,
            "marketing:quotation:approve",
            "1",   // bizStatus: 待审核
            "报价单"
        );
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int voidQuotation(Long quotationId, String voidReason)
    {
        MkQuotation quotation = mkQuotationMapper.selectQuotationById(quotationId);
        if (quotation == null)
        {
            throw new ServiceException("报价单不存在");
        }
        if (!"0".equals(quotation.getQuotationStatus()) && !"1".equals(quotation.getQuotationStatus())
                && !"2".equals(quotation.getQuotationStatus()))
        {
            throw new ServiceException("只有草稿、待审核或已审核状态的报价单才能作废");
        }
        MkQuotation update = new MkQuotation();
        update.setQuotationId(quotationId);
        update.setQuotationStatus("6");
        update.setCancelReason(voidReason);
        update.setUpdateBy(SecurityUtils.getUsername());
        return mkQuotationMapper.updateQuotation(update);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int auditQuotation(Long quotationId, String status, String auditOpinion)
    {
        MkQuotation quotation = mkQuotationMapper.selectQuotationById(quotationId);
        if (quotation == null)
        {
            throw new ServiceException("报价单不存在");
        }
        if (!"1".equals(quotation.getQuotationStatus()))
        {
            throw new ServiceException("只有待审核状态的报价单才能审核");
        }
        // 审核通过变为"已审核(2)"，驳回变为"已驳回(5)"
        String newStatus = "2".equals(status) ? "2" : "5";
        MkQuotation update = new MkQuotation();
        update.setQuotationId(quotationId);
        update.setQuotationStatus(newStatus);
        update.setAuditBy(SecurityUtils.getUsername());
        update.setAuditTime(new java.util.Date());
        update.setAuditOpinion(auditOpinion);
        update.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkQuotationMapper.updateQuotation(update);

        // 发送消息：审核结果通知销售专员
        String resultText = "2".equals(status) ? "已审核通过，可转销售订单" : "被驳回，原因：" + (auditOpinion != null ? auditOpinion : "");
        messageHelper.sendMessage(
            "报价单" + quotation.getQuotationNo() + resultText,
            "审核结果：" + resultText,
            "1",   // 系统通知
            "2".equals(status) ? "1" : "2",  // 通过=普通，驳回=重要
            "mk",
            quotationId,
            "/mk/quotation?id=" + quotationId,
            "marketing:quotation:edit",
            null,
            "报价单"
        );
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public String convertToOrder(Long quotationId)
    {
        MkQuotation quotation = selectQuotationById(quotationId);
        if (quotation == null)
        {
            throw new ServiceException("报价单不存在");
        }
        if (!"2".equals(quotation.getQuotationStatus()))
        {
            throw new ServiceException("只有已审核状态的报价单才能转为销售订单");
        }
        if (quotation.getItemList() == null || quotation.getItemList().isEmpty())
        {
            throw new ServiceException("报价单没有报价明细，无法转为销售订单");
        }
        // 组装销售订单草稿（转单后仍需走订单审核流程）
        MkOrder order = new MkOrder();
        order.setCustomerId(quotation.getCustomerId());
        order.setUserId(quotation.getUserId());
        order.setDeptId(quotation.getDeptId());
        order.setOrderStatus("0");
        order.setSettleType("0");
        order.setRemark("由报价单" + quotation.getQuotationNo() + "转换生成");
        List<MkOrderItem> itemList = new java.util.ArrayList<MkOrderItem>();
        for (MkQuotationDetail detail : quotation.getItemList())
        {
            MkOrderItem item = new MkOrderItem();
            item.setLineNo(detail.getLineNo());
            item.setMaterialId(detail.getMaterialId());
            item.setMaterialCode(detail.getMaterialCode());
            item.setProductName(detail.getProductName());
            item.setProductSpec(detail.getProductSpec());
            item.setUnit(detail.getUnit());
            item.setQuantity(detail.getQuantity() == null ? null : new BigDecimal(detail.getQuantity()));
            item.setUnitPrice(detail.getUnitPrice());
            item.setSubtotal(detail.getSubtotal());
            itemList.add(item);
        }
        order.setItemList(itemList);
        mkOrderService.insertOrder(order);

        // 报价单置为已转订单
        MkQuotation update = new MkQuotation();
        update.setQuotationId(quotationId);
        update.setQuotationStatus("3");
        update.setUpdateBy(SecurityUtils.getUsername());
        mkQuotationMapper.updateQuotation(update);
        return order.getOrderNo();
    }

    /**
     * 计算报价总金额
     */
    private BigDecimal calcTotalAmount(MkQuotation quotation)
    {
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (quotation.getItemList() != null)
        {
            for (MkQuotationDetail item : quotation.getItemList())
            {
                if (item.getSubtotal() != null)
                {
                    totalAmount = totalAmount.add(item.getSubtotal());
                }
                else if (item.getQuantity() != null && item.getUnitPrice() != null)
                {
                    item.setSubtotal(item.getUnitPrice().multiply(new BigDecimal(item.getQuantity())));
                    totalAmount = totalAmount.add(item.getSubtotal());
                }
            }
        }
        return totalAmount;
    }

    /**
     * 插入报价明细
     */
    private void insertItems(MkQuotation quotation)
    {
        if (quotation.getItemList() != null)
        {
            for (MkQuotationDetail item : quotation.getItemList())
            {
                item.setQuotationId(quotation.getQuotationId());
                mkQuotationMapper.insertQuotationItem(item);
            }
        }
    }
}
