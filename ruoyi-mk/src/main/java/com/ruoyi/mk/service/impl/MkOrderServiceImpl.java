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
import com.ruoyi.mk.domain.MkOrder;
import com.ruoyi.mk.domain.MkOrderItem;
import com.ruoyi.mk.domain.MkOrderAuditLog;
import com.ruoyi.mk.mapper.MkOrderMapper;
import com.ruoyi.mk.mapper.MkCustomerMapper;
import com.ruoyi.mk.domain.MkCustomer;
import com.ruoyi.mk.mapper.MkOrderAuditLogMapper;
import com.ruoyi.mk.service.IMkOrderService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.system.utils.MessageHelper;

/**
 * 订单 Service实现
 *
 * 状态流转说明：
 * 0=草稿 → 提交 → 1=待审核（新增页「保存」落草稿，「提交」直接落待审核）
 * 1=待审核 → 审核通过 → 2=已审核 / 审核驳回 → 5=已驳回
 * 5=已驳回 → 修改 → 1=待审核
 * 2=已审核 → 发货(部分) → 3=部分发货 / 发货(全部) → 4=已完成
 * 3=部分发货 → 发货(全部) → 4=已完成
 * 0/1/2 → 作废 → 6=已作废（部分出库/已出库不可作废，已出库更正走冲红）
 *
 * @author ruoyi
 */
@Service
public class MkOrderServiceImpl implements IMkOrderService
{
    @Autowired
    private MkOrderMapper mkOrderMapper;

    @Autowired
    private MkCustomerMapper mkCustomerMapper;

    @Autowired
    private MkOrderAuditLogMapper mkOrderAuditLogMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private MessageHelper messageHelper;

    @Autowired
    private com.ruoyi.mk.service.IMkCreditService mkCreditService;

    @Autowired
    private com.ruoyi.mk.service.IMkApprovalSwitchService mkApprovalSwitchService;

    @Override
    @DataScope(deptAlias = "o", userAlias = "o")
    public List<MkOrder> selectOrderList(MkOrder order)
    {
        return mkOrderMapper.selectOrderList(order);
    }

    @Override
    public MkOrder selectOrderById(Long orderId)
    {
        MkOrder order = mkOrderMapper.selectOrderById(orderId);
        if (order != null)
        {
            List<MkOrderItem> itemList = mkOrderMapper.selectOrderItems(orderId);
            order.setItemList(itemList);
            List<MkOrderAuditLog> auditLogList = mkOrderAuditLogMapper.selectAuditLogByOrderId(orderId);
            order.setAuditLogList(auditLogList);
        }
        return order;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertOrder(MkOrder order)
    {
        order.setDelFlag("0");
        // 归属补全：负责人/部门为空时继承客户负责人，避免单据在数据权限下不可见
        if (order.getCustomerId() != null && (order.getUserId() == null || order.getDeptId() == null))
        {
            MkCustomer owner = mkCustomerMapper.selectCustomerById(order.getCustomerId());
            if (owner != null)
            {
                if (order.getUserId() == null) { order.setUserId(owner.getUserId()); }
                if (order.getDeptId() == null) { order.setDeptId(owner.getDeptId()); }
            }
        }
        if (order.getOrderStatus() == null)
        {
            order.setOrderStatus("0");
        }
        // 自动生成订单编号
        if (StringUtils.isEmpty(order.getOrderNo()))
        {
            order.setOrderNo(mkNumberRuleService.generateNumber("order"));
        }
        // 计算订单总金额
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (order.getItemList() != null)
        {
            for (MkOrderItem item : order.getItemList())
            {
                if (item.getSubtotal() != null)
                {
                    totalAmount = totalAmount.add(item.getSubtotal());
                }
                else if (item.getQuantity() != null && item.getUnitPrice() != null)
                {
                    item.setSubtotal(item.getUnitPrice().multiply(item.getQuantity()));
                    totalAmount = totalAmount.add(item.getSubtotal());
                }
                // 新建订单明细时已发货数量初始化为0
                item.setShippedQty(BigDecimal.ZERO);
            }
        }
        if (order.getOrderAmount() == null)
        {
            order.setOrderAmount(totalAmount);
        }
        // 结算方式默认现结；个人客户强制现结（下单节点拦截）
        if (StringUtils.isEmpty(order.getSettleType()))
        {
            order.setSettleType("0");
        }
        // 信用控制：冻结拦截 + 个人客户现结校验 + 账期额度拦截（超额提示可用余额）
        mkCreditService.checkCreditForOrder(order.getCustomerId(), order.getOrderAmount(), order.getSettleType());
        int rows = mkOrderMapper.insertOrder(order);
        // 插入订单明细
        if (order.getItemList() != null)
        {
            for (MkOrderItem item : order.getItemList())
            {
                item.setOrderId(order.getOrderId());
                mkOrderMapper.insertOrderItem(item);
            }
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertAndSubmitOrder(MkOrder order)
    {
        // 新增页「提交」按钮：保存后直接进入待审核；「保存」按钮仍调用 insertOrder 落草稿
        int rows = insertOrder(order);
        if (rows > 0 && order.getOrderId() != null)
        {
            submitOrder(order.getOrderId());
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateOrder(MkOrder order)
    {
        // 驳回状态修改后重置为待审核，清空审核信息（审核日志保留）
        MkOrder existing = mkOrderMapper.selectOrderById(order.getOrderId());
        if (existing != null && "5".equals(existing.getOrderStatus()))
        {
            order.setOrderStatus("1");
            order.setAuditBy(null);
            order.setAuditTime(null);
            order.setAuditOpinion(null);
        }
        // 删除旧明细，重新插入
        mkOrderMapper.deleteOrderItemsByOrderId(order.getOrderId());
        // 计算订单总金额
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (order.getItemList() != null)
        {
            for (MkOrderItem item : order.getItemList())
            {
                item.setOrderId(order.getOrderId());
                if (item.getSubtotal() != null)
                {
                    totalAmount = totalAmount.add(item.getSubtotal());
                }
                else if (item.getQuantity() != null && item.getUnitPrice() != null)
                {
                    item.setSubtotal(item.getUnitPrice().multiply(item.getQuantity()));
                    totalAmount = totalAmount.add(item.getSubtotal());
                }
                mkOrderMapper.insertOrderItem(item);
            }
        }
        if (order.getOrderAmount() == null)
        {
            order.setOrderAmount(totalAmount);
        }
        // 结算方式默认现结；个人客户强制现结（编辑节点拦截）
        if (StringUtils.isEmpty(order.getSettleType()))
        {
            order.setSettleType("0");
        }
        // 信用控制：冻结拦截 + 个人客户现结校验 + 账期额度拦截（超额提示可用余额）
        mkCreditService.checkCreditForOrder(order.getCustomerId(), order.getOrderAmount(), order.getSettleType());
        return mkOrderMapper.updateOrder(order);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteOrderByIds(Long[] orderIds)
    {
        // 删除关联订单明细
        for (Long orderId : orderIds)
        {
            mkOrderMapper.deleteOrderItemsByOrderId(orderId);
        }
        int rows = mkOrderMapper.deleteOrderByIds(orderIds);
        // 订单删除后同步关闭关联消息提醒，避免消息中心残留"孤儿消息"
        for (Long orderId : orderIds)
        {
            messageHelper.markHandled("mk", orderId);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deliverOrder(MkOrder order)
    {
        // 校验：只有已审核或部分发货状态的订单才能发货
        MkOrder existing = mkOrderMapper.selectOrderById(order.getOrderId());
        if (existing == null)
        {
            throw new ServiceException("订单不存在");
        }
        if (!"2".equals(existing.getOrderStatus()) && !"3".equals(existing.getOrderStatus()))
        {
            throw new ServiceException("只有已审核或部分发货状态的订单才能发货");
        }

        // 更新明细已发货数量
        if (order.getItemList() != null)
        {
            // 一次性查询当前订单所有明细
            List<MkOrderItem> existingItems = mkOrderMapper.selectOrderItems(order.getOrderId());
            for (MkOrderItem item : order.getItemList())
            {
                if (item.getItemId() != null && item.getDeliverQty() != null && item.getDeliverQty().compareTo(BigDecimal.ZERO) > 0)
                {
                    // 查找当前明细
                    MkOrderItem existingItem = null;
                    for (MkOrderItem ei : existingItems)
                    {
                        if (ei.getItemId().equals(item.getItemId()))
                        {
                            existingItem = ei;
                            break;
                        }
                    }
                    if (existingItem == null)
                    {
                        throw new ServiceException("订单明细不存在：" + item.getItemId());
                    }
                    // 累加已发货数量（使用BigDecimal）
                    BigDecimal currentShipped = existingItem.getShippedQty() != null ? existingItem.getShippedQty() : BigDecimal.ZERO;
                    BigDecimal newShippedQty = currentShipped.add(item.getDeliverQty());
                    // 校验不能超过订购数量
                    BigDecimal orderQty = existingItem.getQuantity() != null ? existingItem.getQuantity() : BigDecimal.ZERO;
                    if (newShippedQty.compareTo(orderQty) > 0)
                    {
                        throw new ServiceException("商品【" + existingItem.getProductName() + "】发货数量不能超过订购数量");
                    }
                    existingItem.setShippedQty(newShippedQty);
                    mkOrderMapper.updateItemShippedQty(existingItem);
                }
            }
        }

        // 重新查询所有明细，判断是否全部发货完成
        List<MkOrderItem> allItems = mkOrderMapper.selectOrderItems(order.getOrderId());
        boolean allDelivered = true;
        for (MkOrderItem item : allItems)
        {
            BigDecimal shipped = item.getShippedQty() != null ? item.getShippedQty() : BigDecimal.ZERO;
            BigDecimal orderQty = item.getQuantity() != null ? item.getQuantity() : BigDecimal.ZERO;
            if (shipped.compareTo(orderQty) < 0)
            {
                allDelivered = false;
            }
        }

        // 判断订单新状态
        String newStatus;
        if (allDelivered)
        {
            // 全部发货完成
            newStatus = "4"; // 已完成
            order.setFinishTime(new java.util.Date());
        }
        else
        {
            // 部分发货
            newStatus = "3"; // 部分发货
        }
        order.setOrderStatus(newStatus);
        order.setUpdateBy(SecurityUtils.getUsername());
        // 如果是首次发货，设置发货时间
        if (existing.getDeliverTime() == null && order.getDeliverTime() == null)
        {
            order.setDeliverTime(new java.util.Date());
        }
        return mkOrderMapper.deliverOrder(order);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int submitOrder(Long orderId)
    {
        MkOrder order = mkOrderMapper.selectOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("订单不存在");
        }
        if (!"0".equals(order.getOrderStatus()) && !"5".equals(order.getOrderStatus()))
        {
            throw new ServiceException("只有草稿或已驳回状态的订单才能提交");
        }
        MkOrder update = new MkOrder();
        update.setOrderId(orderId);
        update.setOrderStatus("1");
        update.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkOrderMapper.updateOrder(update);

        // 审批开关关闭时：跳过待审核环节，直接复用审核逻辑自动通过（信用额度校验仍会执行）
        if (!mkApprovalSwitchService.isEnabled("mk_order_audit"))
        {
            auditOrder(orderId, "2", com.ruoyi.mk.service.IMkApprovalSwitchService.AUTO_AUDIT_OPINION);
            return rows;
        }

        // 发送消息：销售订单待审核
        String content = "客户：" + (order.getCustomerName() != null ? order.getCustomerName() : "-")
                + "，金额：￥" + (order.getOrderAmount() != null ? order.getOrderAmount().toPlainString() : "0");
        messageHelper.sendMessage(
            "销售订单" + order.getOrderNo() + "待审核",
            content,
            "3",   // 审批消息
            "2",   // 重要
            "mk",
            orderId,
            "/mk/contract/order?id=" + orderId,
            "marketing:order:approve",
"1",   // bizStatus: 待审核
"销售订单"  // bizEntryName
);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int voidOrder(Long orderId, String voidReason)
    {
        MkOrder order = mkOrderMapper.selectOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("订单不存在");
        }
        // 仅未影响库存/应收的单据可直接作废（部分出库/已出库需走冲红对冲）
        if (!"0".equals(order.getOrderStatus()) && !"1".equals(order.getOrderStatus())
                && !"2".equals(order.getOrderStatus()))
        {
            throw new ServiceException("只有草稿、待审核或已审核（未出库）状态的订单才能作废；已出库订单请走「冲红」处理");
        }
        MkOrder update = new MkOrder();
        update.setOrderId(orderId);
        update.setOrderStatus("6");
        update.setCancelReason(voidReason);
        update.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkOrderMapper.updateOrder(update);

        // 发送消息：销售订单作废
        messageHelper.sendMessage(
            "销售订单" + order.getOrderNo() + "已作废",
            "作废原因：" + (voidReason != null ? voidReason : "-"),
            "1",   // 系统通知
            "2",   // 重要
            "mk",
            orderId,
            "/mk/contract/order?id=" + orderId,
"marketing:order:list",
            null,
            "销售订单"  // bizEntryName
);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int auditOrder(Long orderId, String status, String auditOpinion)
    {
        MkOrder order = mkOrderMapper.selectOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("订单不存在");
        }
        if (!"1".equals(order.getOrderStatus()))
        {
            throw new ServiceException("只有待审核状态的订单才能审核");
        }
        // 审核通过前二次校验（双节点拦截）：个人客户现结 + 账期信用额度
        if ("2".equals(status))
        {
            mkCreditService.checkCreditForOrder(order.getCustomerId(), order.getOrderAmount(), order.getSettleType());
        }
        // 审核通过变为"已审核(2)"，驳回变为"已驳回(5)"
        String newStatus = "2".equals(status) ? "2" : "5";
        MkOrder update = new MkOrder();
        update.setOrderId(orderId);
        update.setOrderStatus(newStatus);
        update.setAuditBy(SecurityUtils.getUsername());
        update.setAuditTime(new java.util.Date());
        update.setAuditOpinion(auditOpinion);
        update.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkOrderMapper.updateOrder(update);

        // 写入审核日志
        MkOrderAuditLog auditLog = new MkOrderAuditLog();
        auditLog.setOrderId(orderId);
        auditLog.setAuditBy(SecurityUtils.getUsername());
        auditLog.setAuditRemark(auditOpinion);
        // auditAction: 1=通过 2=驳回
        if ("2".equals(status))
        {
            auditLog.setAuditAction("1");
        }
        else
        {
            auditLog.setAuditAction("2");
        }
        mkOrderAuditLogMapper.insertAuditLog(auditLog);

        // 发送消息：审核结果通知销售专员
        String resultText = "2".equals(status) ? "已审核通过，可安排发货" : "被驳回，原因：" + (auditOpinion != null ? auditOpinion : "");
        messageHelper.sendMessage(
            "销售订单" + order.getOrderNo() + resultText,
            "审核结果：" + resultText,
            "1",   // 系统通知
            "2".equals(status) ? "1" : "2",  // 通过=普通，驳回=重要
            "mk",
            orderId,
            "/mk/contract/order?id=" + orderId,
"marketing:order:edit",
            null,
            "销售订单"  // bizEntryName
);

        return rows;
    }
}
