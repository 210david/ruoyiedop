package com.ruoyi.mk.service.impl;

import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.mk.domain.MkOrder;
import com.ruoyi.mk.domain.MkOrderItem;
import com.ruoyi.mk.domain.MkOrderReturn;
import com.ruoyi.mk.domain.MkOrderReturnApproveLog;
import com.ruoyi.mk.domain.MkOrderReturnItem;
import com.ruoyi.mk.mapper.MkOrderMapper;
import com.ruoyi.mk.mapper.MkOrderReturnApproveLogMapper;
import com.ruoyi.mk.mapper.MkOrderReturnMapper;
import com.ruoyi.mk.service.IMkOrderReturnService;
import com.ruoyi.mk.service.IMkNumberRuleService;

/**
 * 订单退货 Service实现
 *
 * @author ruoyi
 */
@Service
public class MkOrderReturnServiceImpl implements IMkOrderReturnService
{
    @Autowired
    private MkOrderReturnMapper mkOrderReturnMapper;

    @Autowired
    private MkOrderMapper mkOrderMapper;

    @Autowired
    private MkOrderReturnApproveLogMapper mkOrderReturnApproveLogMapper;

    @Autowired
    private com.ruoyi.mk.mapper.MkPaymentPlanMapper mkPaymentPlanMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private com.ruoyi.mk.service.IMkApprovalSwitchService mkApprovalSwitchService;

    @Override
    public List<MkOrderReturn> selectReturnList(MkOrderReturn orderReturn)
    {
        return mkOrderReturnMapper.selectReturnList(orderReturn);
    }

    @Override
    public MkOrderReturn selectReturnById(Long returnId)
    {
        MkOrderReturn orderReturn = mkOrderReturnMapper.selectReturnById(returnId);
        if (orderReturn != null)
        {
            List<MkOrderReturnItem> detailList = mkOrderReturnMapper.selectReturnItemsByReturnId(returnId);
            orderReturn.setDetailList(detailList);
            List<MkOrderReturnApproveLog> approveLogList = mkOrderReturnApproveLogMapper.selectApproveLogByReturnId(returnId);
            orderReturn.setApproveLogList(approveLogList);
        }
        return orderReturn;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertReturn(MkOrderReturn orderReturn)
    {
        if (orderReturn.getCreateBy() == null || orderReturn.getCreateBy().isEmpty())
        {
            orderReturn.setCreateBy(SecurityUtils.getUsername());
        }
        if (orderReturn.getReturnStatus() == null)
        {
            orderReturn.setReturnStatus("4"); // 草稿
        }
        // 自动生成退货编号
        if (orderReturn.getReturnNo() == null || orderReturn.getReturnNo().isEmpty())
        {
            orderReturn.setReturnNo(mkNumberRuleService.generateNumber("return"));
        }
        // 从订单补充客户信息
        if (orderReturn.getOrderId() != null)
        {
            MkOrder order = mkOrderMapper.selectOrderById(orderReturn.getOrderId());
            if (order != null)
            {
                orderReturn.setOrderNo(order.getOrderNo());
                orderReturn.setCustomerId(order.getCustomerId());
                orderReturn.setCustomerName(order.getCustomerName());
            }
        }
        // 计算退货总金额（如果明细存在则自动汇总）
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (orderReturn.getDetailList() != null && !orderReturn.getDetailList().isEmpty())
        {
            for (MkOrderReturnItem item : orderReturn.getDetailList())
            {
                if (item.getReturnQty() != null && item.getUnitPrice() != null)
                {
                    item.setReturnAmount(item.getReturnQty().multiply(item.getUnitPrice()));
                }
                if (item.getReturnAmount() != null)
                {
                    totalAmount = totalAmount.add(item.getReturnAmount());
                }
            }
            // 明细存在时自动覆盖退货金额
            orderReturn.setReturnAmount(totalAmount);
        }
        validateReturnQty(orderReturn.getOrderId(), orderReturn.getDetailList());
        // 订单状态只反映销售主流程，退货不再改写订单状态
        int rows = mkOrderReturnMapper.insertReturn(orderReturn);
        // 插入退货明细
        if (orderReturn.getDetailList() != null)
        {
            for (MkOrderReturnItem item : orderReturn.getDetailList())
            {
                item.setReturnId(orderReturn.getReturnId());
                item.setCreateBy(SecurityUtils.getUsername());
                mkOrderReturnMapper.insertReturnItem(item);
            }
        }
        return rows;
    }

    @Override
    public int deleteReturnByIds(Long[] returnIds)
    {
        for (Long returnId : returnIds)
        {
            MkOrderReturn existing = mkOrderReturnMapper.selectReturnById(returnId);
            if (existing != null && existing.getReturnStatus() != null
                    && !"4".equals(existing.getReturnStatus()) && !"2".equals(existing.getReturnStatus()))
            {
                throw new ServiceException("只有草稿或已驳回状态的退货单才能删除；已通过/已入库/已退货的退货单请走退款流程");
            }
        }
        return mkOrderReturnMapper.deleteReturnByIds(returnIds);
    }

    /** 校验退货数量不能超过（已发货 - 已退） */
    private void validateReturnQty(Long orderId, List<MkOrderReturnItem> detailList)
    {
        if (orderId == null || detailList == null || detailList.isEmpty())
        {
            return;
        }
        List<MkOrderItem> orderItems = mkOrderMapper.selectOrderItems(orderId);
        for (MkOrderReturnItem detail : detailList)
        {
            if (detail.getReturnQty() == null || (detail.getOrderItemId() == null && detail.getProductName() == null))
            {
                continue;
            }
            MkOrderItem matched = null;
            for (MkOrderItem item : orderItems)
            {
                boolean sameItem = detail.getOrderItemId() != null && detail.getOrderItemId().equals(item.getItemId());
                boolean sameMaterial = detail.getOrderItemId() == null && detail.getMaterialId() != null
                        && detail.getMaterialId().equals(item.getMaterialId());
                boolean sameName = detail.getOrderItemId() == null && detail.getMaterialId() == null
                        && detail.getProductName() != null && detail.getProductName().equals(item.getProductName());
                if (sameItem || sameMaterial || sameName)
                {
                    matched = item;
                    break;
                }
            }
            // 换发商品没有订单明细，按物料ID核销净可退数量
            Long materialId = detail.getMaterialId() != null ? detail.getMaterialId()
                    : (matched != null ? matched.getMaterialId() : null);
            if (materialId == null)
            {
                throw new ServiceException("退货商品不在关联订单中，请核对");
            }
            BigDecimal canReturn = mkOrderMapper.selectNetReturnableQty(orderId, materialId);
            if (canReturn == null || canReturn.signum() < 0)
            {
                canReturn = BigDecimal.ZERO;
            }
            if (detail.getReturnQty().compareTo(canReturn) > 0)
            {
                String productName = detail.getProductName() != null ? detail.getProductName()
                        : (matched != null ? matched.getProductName() : "");
                throw new ServiceException("商品【" + productName + "】可退数量不足，最多可退 "
                        + canReturn.stripTrailingZeros().toPlainString());
            }
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateReturn(MkOrderReturn orderReturn)
    {
        MkOrderReturn existing = mkOrderReturnMapper.selectReturnById(orderReturn.getReturnId());
        if (existing == null)
        {
            throw new ServiceException("退货单不存在");
        }
        if (!"2".equals(existing.getReturnStatus()) && !"4".equals(existing.getReturnStatus()))
        {
            throw new ServiceException("只有已驳回或草稿状态的退货单才能修改");
        }
        // 计算退货总金额（如果明细存在则自动汇总）
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (orderReturn.getDetailList() != null && !orderReturn.getDetailList().isEmpty())
        {
            for (MkOrderReturnItem item : orderReturn.getDetailList())
            {
                if (item.getReturnQty() != null && item.getUnitPrice() != null)
                {
                    item.setReturnAmount(item.getReturnQty().multiply(item.getUnitPrice()));
                }
                if (item.getReturnAmount() != null)
                {
                    totalAmount = totalAmount.add(item.getReturnAmount());
                }
            }
            orderReturn.setReturnAmount(totalAmount);
        }
        validateReturnQty(orderReturn.getOrderId(), orderReturn.getDetailList());
        orderReturn.setReturnStatus("4"); // 修改后回到草稿状态
        orderReturn.setUpdateBy(SecurityUtils.getUsername());
        // 删除旧明细，插入新明细
        mkOrderReturnMapper.deleteReturnItemsByReturnId(orderReturn.getReturnId());
        if (orderReturn.getDetailList() != null)
        {
            for (MkOrderReturnItem item : orderReturn.getDetailList())
            {
                item.setReturnId(orderReturn.getReturnId());
                item.setCreateBy(SecurityUtils.getUsername());
                mkOrderReturnMapper.insertReturnItem(item);
            }
        }
        return mkOrderReturnMapper.updateReturn(orderReturn);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int submitReturn(Long returnId)
    {
        MkOrderReturn orderReturn = mkOrderReturnMapper.selectReturnById(returnId);
        if (orderReturn == null)
        {
            throw new ServiceException("退货单不存在");
        }
        if (!("4".equals(orderReturn.getReturnStatus()) || "2".equals(orderReturn.getReturnStatus())))
        {
            throw new ServiceException("只有草稿或已驳回状态的退货单才能提交审批");
        }
        // 提交前按当前净可退数量复核，避免草稿期间被换货/他单占用
        validateReturnQty(orderReturn.getOrderId(), mkOrderReturnMapper.selectReturnItemsByReturnId(returnId));
        orderReturn.setReturnStatus("0"); // 待审批
        orderReturn.setUpdateBy(SecurityUtils.getUsername());
        // 写入审批记录
        MkOrderReturnApproveLog approveLog = new MkOrderReturnApproveLog();
        approveLog.setReturnId(returnId);
        approveLog.setActionType("1");
        approveLog.setApproveOpinion("提交审批");
        approveLog.setApproveBy(SecurityUtils.getUsername());
        mkOrderReturnApproveLogMapper.insertApproveLog(approveLog);
        int rows = mkOrderReturnMapper.updateReturn(orderReturn);
        // 审批开关关闭时：直接复用审批逻辑自动通过（写审批日志，退货单进入待入库）
        if (rows > 0 && !mkApprovalSwitchService.isEnabled("mk_order_return"))
        {
            approveReturn(returnId, true, com.ruoyi.mk.service.IMkApprovalSwitchService.AUTO_AUDIT_OPINION);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int approveReturn(Long returnId, boolean approved, String opinion)
    {
        MkOrderReturn orderReturn = mkOrderReturnMapper.selectReturnById(returnId);
        if (orderReturn == null)
        {
            throw new ServiceException("退货记录不存在");
        }
        if (!"0".equals(orderReturn.getReturnStatus()))
        {
            throw new ServiceException("非待审批状态的退货不能操作");
        }
        orderReturn.setReturnStatus(approved ? "1" : "2");
        orderReturn.setApproveOpinion(opinion);
        orderReturn.setApproveBy(SecurityUtils.getUsername());
        orderReturn.setApproveTime(new Date());
        // 驳回时恢复订单原状态
        if (!approved && orderReturn.getOrderId() != null)
        {
            MkOrder order = mkOrderMapper.selectOrderById(orderReturn.getOrderId());
            if (order != null)
            {
                // 按明细出库实况恢复原状态：全部出库=4、部分出库=3、未出库=2
                java.util.List<MkOrderItem> items = mkOrderMapper.selectOrderItems(orderReturn.getOrderId());
                boolean anyShipped = false;
                boolean allShipped = !items.isEmpty();
                for (MkOrderItem it : items)
                {
                    java.math.BigDecimal shipped = it.getShippedQty() == null ? java.math.BigDecimal.ZERO : it.getShippedQty();
                    java.math.BigDecimal qty = it.getQuantity() == null ? java.math.BigDecimal.ZERO : it.getQuantity();
                    if (shipped.compareTo(java.math.BigDecimal.ZERO) > 0) { anyShipped = true; }
                    if (shipped.compareTo(qty) < 0) { allShipped = false; }
                }
                String originalStatus = allShipped ? "4" : (anyShipped ? "3" : "2");
                MkOrder orderUpdate = new MkOrder();
                orderUpdate.setOrderId(orderReturn.getOrderId());
                orderUpdate.setOrderStatus(originalStatus);
                orderUpdate.setUpdateBy(SecurityUtils.getUsername());
                mkOrderMapper.updateOrder(orderUpdate);
            }
        }
        // 写入审批记录
        MkOrderReturnApproveLog approveLog = new MkOrderReturnApproveLog();
        approveLog.setReturnId(returnId);
        approveLog.setActionType(approved ? "2" : "3");
        approveLog.setApproveOpinion(opinion);
        approveLog.setApproveBy(SecurityUtils.getUsername());
        mkOrderReturnApproveLogMapper.insertApproveLog(approveLog);
        int rows = mkOrderReturnMapper.updateReturn(orderReturn);
        // 退货审核通过后，同步订单收款计划的退货金额，并按净应收重算回款状态
        if (approved && orderReturn.getOrderId() != null)
        {
            mkPaymentPlanMapper.syncReturnAmountByOrderId(orderReturn.getOrderId());
            mkPaymentPlanMapper.refreshPaymentStatusByOrderId(orderReturn.getOrderId());
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int refundReturn(Long returnId, BigDecimal refundAmount, Date refundDate)
    {
        MkOrderReturn orderReturn = mkOrderReturnMapper.selectReturnById(returnId);
        if (orderReturn == null)
        {
            throw new ServiceException("退货记录不存在");
        }
        String st = orderReturn.getReturnStatus();
        if (!"1".equals(st) && !"5".equals(st) && !"6".equals(st))
        {
            throw new ServiceException("只有已通过或部分/已退货入库的退货单才能执行退款");
        }
        if (refundAmount == null || refundAmount.compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("退款金额必须大于 0");
        }
        // 退款与入库状态分离：refund_amount 按累计已退金额保存，不改变退货/入库状态
        BigDecimal alreadyRefunded = orderReturn.getRefundAmount() == null ? BigDecimal.ZERO : orderReturn.getRefundAmount();
        BigDecimal totalRefund = alreadyRefunded.add(refundAmount);
        if (orderReturn.getReturnAmount() != null && totalRefund.compareTo(orderReturn.getReturnAmount()) > 0)
        {
            throw new ServiceException("累计退款不能超过退货金额 " + orderReturn.getReturnAmount() + " 元，当前已退 " + alreadyRefunded + " 元");
        }
        Long orderId = orderReturn.getOrderId();
        if (orderId != null && orderId > 0)
        {
            BigDecimal actualAmount = mkPaymentPlanMapper.selectActualAmountByOrderId(orderId);
            BigDecimal refundedAmount = mkOrderReturnMapper.selectRefundedAmountByOrderId(orderId);
            if (actualAmount != null && actualAmount.compareTo(BigDecimal.ZERO) > 0
                    && refundedAmount.add(refundAmount).compareTo(actualAmount) > 0)
            {
                throw new ServiceException("累计退款 " + refundedAmount.add(refundAmount)
                        + " 元超过订单已收金额 " + actualAmount + " 元，请核对收款记录");
            }
        }
        orderReturn.setRefundAmount(totalRefund);
        orderReturn.setRefundDate(refundDate);
        orderReturn.setUpdateBy(SecurityUtils.getUsername());
        // 退款不改订单状态，售后进度由退货单自身维护
        return mkOrderReturnMapper.updateReturn(orderReturn);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int voidReturn(Long returnId, String voidReason)
    {
        MkOrderReturn orderReturn = mkOrderReturnMapper.selectReturnById(returnId);
        if (orderReturn == null)
        {
            throw new ServiceException("退货记录不存在");
        }
        String st = orderReturn.getReturnStatus();
        if ("9".equals(st))
        {
            throw new ServiceException("该退货单已作废");
        }
        if ("3".equals(st) || "6".equals(st))
        {
            throw new ServiceException("已退款/已退货入库的退货单不能作废；如需处理请先走财务退款/入库冲销");
        }
        if ("5".equals(st))
        {
            throw new ServiceException("已部分退货入库的退货单不能作废，请先完成或冲销入库");
        }
        BigDecimal refunded = orderReturn.getRefundAmount() == null ? BigDecimal.ZERO : orderReturn.getRefundAmount();
        if (refunded.compareTo(BigDecimal.ZERO) > 0)
        {
            throw new ServiceException("该退货单已发生退款 " + refunded.toPlainString() + " 元，不能作废；如需处理请先走财务退款冲销");
        }
        if (voidReason == null || voidReason.trim().isEmpty())
        {
            throw new ServiceException("请填写作废原因");
        }
        int rows = mkOrderReturnMapper.markReturnVoid(returnId, SecurityUtils.getUsername());
        if (rows < 1)
        {
            throw new ServiceException("退货单状态已变化，作废失败，请刷新后重试");
        }
        MkOrderReturnApproveLog approveLog = new MkOrderReturnApproveLog();
        approveLog.setReturnId(returnId);
        approveLog.setActionType("4");
        approveLog.setApproveOpinion("作废：" + voidReason.trim());
        approveLog.setApproveBy(SecurityUtils.getUsername());
        mkOrderReturnApproveLogMapper.insertApproveLog(approveLog);
        // 已审批通过的退货单作废后，重算订单退货金额与回款状态（作废状态不参与汇总）
        if ("1".equals(st) && orderReturn.getOrderId() != null)
        {
            mkPaymentPlanMapper.syncReturnAmountByOrderId(orderReturn.getOrderId());
            mkPaymentPlanMapper.refreshPaymentStatusByOrderId(orderReturn.getOrderId());
        }
        return rows;
    }
}
