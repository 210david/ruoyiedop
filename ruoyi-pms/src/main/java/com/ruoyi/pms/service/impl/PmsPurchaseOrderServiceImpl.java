package com.ruoyi.pms.service.impl;

import com.ruoyi.common.annotation.DataScope;
import java.util.HashMap;
import java.util.Map;


import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.pms.domain.PmsPurchaseOrder;
import com.ruoyi.pms.domain.PmsPurchaseOrderDetail;
import com.ruoyi.pms.domain.PmsOrderAuditLog;
import com.ruoyi.pms.mapper.PmsPurchaseOrderMapper;
import com.ruoyi.pms.mapper.PmsOrderAuditLogMapper;
import com.ruoyi.pms.mapper.PmsReceiveMapper;
import com.ruoyi.pms.service.IPmsPurchaseOrderService;
import com.ruoyi.pms.service.IPmsPaymentPlanService;
import com.ruoyi.pms.domain.PmsPaymentPlan;
import com.ruoyi.mk.mapper.MkSupplierApMapper;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mk.service.IMkApprovalSwitchService;
import com.ruoyi.system.utils.MessageHelper;

/**
 * 采购订单 Service实现
 *
 * @author ruoyi
 */
@Service
public class PmsPurchaseOrderServiceImpl implements IPmsPurchaseOrderService
{
    @Autowired
    private PmsPurchaseOrderMapper pmsPurchaseOrderMapper;

    @Autowired
    private PmsOrderAuditLogMapper pmsOrderAuditLogMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private IMkApprovalSwitchService mkApprovalSwitchService;

    @Autowired
    private MessageHelper messageHelper;

    @Autowired
    private IPmsPaymentPlanService pmsPaymentPlanService;

    @Autowired
    private PmsReceiveMapper pmsReceiveMapper;

    @Autowired
    private MkSupplierApMapper supplierApMapper;

    @Override
    @DataScope(deptAlias = "pms_purchase_order")
    public List<PmsPurchaseOrder> selectPurchaseOrderList(PmsPurchaseOrder order)
    {
        return pmsPurchaseOrderMapper.selectPurchaseOrderList(order);
    }

    @Override
    public PmsPurchaseOrder selectPurchaseOrderById(Long orderId)
    {
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        if (order != null)
        {
            order.setDetailList(pmsPurchaseOrderMapper.selectOrderDetailByOrderId(orderId));
            order.setAuditLogList(pmsOrderAuditLogMapper.selectAuditLogByOrderId(orderId));
        }
        return order;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertPurchaseOrder(PmsPurchaseOrder order)
    {
        validateDetailPrice(order.getDetailList());
        if (StringUtils.isEmpty(order.getOrderNo()))
        {
            Map<String, String> params = new HashMap<>();
        order.setOrderNo(mkNumberRuleService.generateNumber("pms_purchase", params));
        }
        order.setDelFlag("0");
        if (order.getStatus() == null)
        {
            order.setStatus("0");
        }
        if (order.getReceivedAmount() == null)
        {
            order.setReceivedAmount(BigDecimal.ZERO);
        }
        // 计算总数量和总金额
        BigDecimal totalQty = BigDecimal.ZERO;
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (order.getDetailList() != null)
        {
            for (PmsPurchaseOrderDetail d : order.getDetailList())
            {
                if (d.getQty() != null)
                {
                    totalQty = totalQty.add(d.getQty());
                }
                if (d.getAmount() != null)
                {
                    totalAmount = totalAmount.add(d.getAmount());
                }
                else if (d.getQty() != null && d.getUnitPrice() != null)
                {
                    d.setAmount(d.getQty().multiply(d.getUnitPrice()));
                    totalAmount = totalAmount.add(d.getAmount());
                }
                d.setReceivedQty(BigDecimal.ZERO);
                d.setDelFlag("0");
            }
        }
        order.setTotalQty(totalQty);
        order.setTotalAmount(totalAmount);
        int rows = pmsPurchaseOrderMapper.insertPurchaseOrder(order);
        // 插入明细
        if (order.getDetailList() != null)
        {
            for (PmsPurchaseOrderDetail d : order.getDetailList())
            {
                d.setOrderId(order.getOrderId());
                d.setDelFlag("0");
                pmsPurchaseOrderMapper.insertOrderDetail(d);
            }
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updatePurchaseOrder(PmsPurchaseOrder order)
    {
        validateDetailPrice(order.getDetailList());
        // 驳回状态修改后重置为待审批，清空审核信息（审核日志保留）
        PmsPurchaseOrder existing = pmsPurchaseOrderMapper.selectPurchaseOrderById(order.getOrderId());
        if (existing != null && "7".equals(existing.getStatus()))
        {
            order.setStatus("1");
            order.setAuditBy(null);
            order.setAuditTime(null);
            order.setAuditOpinion(null);
        }
        // 删除旧明细，重新插入
        pmsPurchaseOrderMapper.deleteOrderDetailByOrderId(order.getOrderId());
        BigDecimal totalQty = BigDecimal.ZERO;
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (order.getDetailList() != null)
        {
            for (PmsPurchaseOrderDetail d : order.getDetailList())
            {
                d.setOrderId(order.getOrderId());
                if (d.getQty() != null)
                {
                    totalQty = totalQty.add(d.getQty());
                }
                if (d.getAmount() != null)
                {
                    totalAmount = totalAmount.add(d.getAmount());
                }
                else if (d.getQty() != null && d.getUnitPrice() != null)
                {
                    d.setAmount(d.getQty().multiply(d.getUnitPrice()));
                    totalAmount = totalAmount.add(d.getAmount());
                }
                d.setDelFlag("0");
                pmsPurchaseOrderMapper.insertOrderDetail(d);
            }
        }
        order.setTotalQty(totalQty);
        order.setTotalAmount(totalAmount);
        return pmsPurchaseOrderMapper.updatePurchaseOrder(order);
    }

    /**
     * 校验采购明细单价必填且必须大于0（保存与修改时统一拦截）
     */
    private void validateDetailPrice(List<PmsPurchaseOrderDetail> detailList)
    {
        if (detailList == null || detailList.isEmpty())
        {
            return;
        }
        for (int i = 0; i < detailList.size(); i++)
        {
            PmsPurchaseOrderDetail d = detailList.get(i);
            if (d.getUnitPrice() == null || d.getUnitPrice().compareTo(BigDecimal.ZERO) <= 0)
            {
                throw new ServiceException("第" + (i + 1) + "行明细单价必填且必须大于0");
            }
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePurchaseOrderByIds(Long[] orderIds)
    {
        // 删除订单前同步清理审批通过时生成的应付信息与供应商应付往来账，避免统计残留
        for (Long orderId : orderIds)
        {
            PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
            if (order == null)
            {
                continue;
            }
            // 清理付款管理应付信息（含未确认付款记录；已有确认付款会被拦截）
            PmsPaymentPlan plan = pmsPaymentPlanService.selectPaymentPlanByOrderId(orderId);
            if (plan != null)
            {
                pmsPaymentPlanService.deletePaymentPlanByIds(new Long[]{ plan.getPlanId() });
            }
            // 清理供应商应付往来账（含冲红记录）
            if (order.getOrderNo() != null)
            {
                pmsPurchaseOrderMapper.deleteApByRefNo(order.getOrderNo());
            }
        }
        int rows = pmsPurchaseOrderMapper.deletePurchaseOrderByIds(orderIds);
        // 采购订单删除后同步关闭关联消息提醒，避免消息中心残留"孤儿消息"
        for (Long orderId : orderIds)
        {
            messageHelper.markHandled("pms", orderId);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int submitPurchaseOrder(Long orderId)
    {
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("采购订单不存在");
        }
        if (!"0".equals(order.getStatus()) && !"7".equals(order.getStatus()))
        {
            throw new ServiceException("只有草稿或已驳回状态的采购订单才能提交审批");
        }
        List<PmsPurchaseOrderDetail> details = pmsPurchaseOrderMapper.selectOrderDetailByOrderId(orderId);
        if (details == null || details.isEmpty())
        {
            throw new ServiceException("采购订单明细不能为空，无法提交");
        }
        order.setStatus("1");
        int rows = pmsPurchaseOrderMapper.updatePurchaseOrder(order);

        // 审批开关关闭时，系统自动审批通过（仿营销模块：直接转为已下单并生成应付）
        if (!mkApprovalSwitchService.isEnabled("pms_order_audit"))
        {
            return auditPurchaseOrder(orderId, "2", IMkApprovalSwitchService.AUTO_AUDIT_OPINION);
        }

        // 发送消息给有审批权限的角色
        String content = "供应商：" + (order.getSupplierName() != null ? order.getSupplierName() : "-")
                + "，金额：￥" + (order.getTotalAmount() != null ? order.getTotalAmount().toPlainString() : "0");
        messageHelper.sendMessage(
            "采购订单" + order.getOrderNo() + "待审批",
            content,
            "3",   // 审批消息
            "2",   // 重要
            "pms",
            orderId,
            "/pms/contract/order?id=" + orderId,
            "pms:order:approve",
"1",   // bizStatus: 待审批
"采购订单"  // bizEntryName
);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int auditPurchaseOrder(Long orderId, String status, String auditOpinion)
    {
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("采购订单不存在");
        }
        if (!"1".equals(order.getStatus()))
        {
            throw new ServiceException("只有待审批状态的采购订单才能审批");
        }
        // 审批通过变为"已下单(3)"，驳回变为"已驳回(7)"
        String newStatus = "2".equals(status) ? "3" : "7";
        order.setStatus(newStatus);
        order.setAuditBy(SecurityUtils.getUsername());
        order.setAuditTime(new Date());
        order.setAuditOpinion(auditOpinion);
        int rows = pmsPurchaseOrderMapper.updatePurchaseOrder(order);

        // 写入审核日志（永久留存）
        PmsOrderAuditLog auditLog = new PmsOrderAuditLog();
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
        pmsOrderAuditLogMapper.insertAuditLog(auditLog);

        // 审批通过后自动生成应付信息（仿销售订单审核生成收款计划）
        if ("2".equals(status) && pmsPaymentPlanService.selectPaymentPlanByOrderId(orderId) == null)
        {
            PmsPaymentPlan plan = new PmsPaymentPlan();
            plan.setOrderId(orderId);
            plan.setSupplierId(order.getSupplierId());
            plan.setPlanAmount(order.getTotalAmount());
            plan.setPlanDate(order.getOrderDate() != null ? order.getOrderDate() : new Date());
            plan.setCreateBy(SecurityUtils.getUsername());
            pmsPaymentPlanService.insertPaymentPlan(plan);
        }

        // 审批通过后写入供应商应付往来账（mk_supplier_ap，原进货开单逻辑合并；已记账不重复）
        if ("2".equals(status) && order.getSupplierId() != null && order.getTotalAmount() != null
            && pmsPurchaseOrderMapper.selectApAmountByRefNo(order.getOrderNo()).compareTo(BigDecimal.ZERO) == 0)
        {
            supplierApMapper.insertAp(order.getSupplierId(), "purchase", order.getOrderNo(),
                order.getTotalAmount(), "采购应付", SecurityUtils.getUsername());
        }

        // 发送审批结果消息给采购专员
        String resultText = "2".equals(status) ? "已审批通过，请安排下单" : "被驳回，原因：" + (auditOpinion != null ? auditOpinion : "");
        messageHelper.sendMessage(
            "采购订单" + order.getOrderNo() + resultText,
            "审批结果：" + resultText,
            "1",   // 系统通知
            "2".equals(status) ? "1" : "2",  // 通过=普通，驳回=重要
            "pms",
            orderId,
            "/pms/contract/order?id=" + orderId,
"pms:order:edit",
            null,
            "采购订单"  // bizEntryName
);

        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateOrderReceivedQty(Long orderId, Long orderDetailId, BigDecimal receivedQty, BigDecimal receivedAmount)
    {
        // 更新采购订单明细的已收数量
        PmsPurchaseOrderDetail detail = pmsPurchaseOrderMapper.selectOrderDetailById(orderDetailId);
        if (detail == null)
        {
            throw new ServiceException("采购订单明细不存在");
        }
        
        // 累加已收数量
        BigDecimal newReceivedQty = detail.getReceivedQty() != null ? detail.getReceivedQty().add(receivedQty) : receivedQty;
        detail.setReceivedQty(newReceivedQty);
        pmsPurchaseOrderMapper.updateOrderDetail(detail);
        
        // 重新计算采购订单的总已收数量和已收金额
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        List<PmsPurchaseOrderDetail> details = pmsPurchaseOrderMapper.selectOrderDetailByOrderId(orderId);
        
        BigDecimal totalReceivedQty = BigDecimal.ZERO;
        BigDecimal totalReceivedAmount = BigDecimal.ZERO;
        BigDecimal totalQty = BigDecimal.ZERO;
        
        for (PmsPurchaseOrderDetail d : details)
        {
            if (d.getReceivedQty() != null)
            {
                totalReceivedQty = totalReceivedQty.add(d.getReceivedQty());
                // 计算已收金额（按单价计算）
                if (d.getUnitPrice() != null)
                {
                    totalReceivedAmount = totalReceivedAmount.add(d.getReceivedQty().multiply(d.getUnitPrice()));
                }
            }
            if (d.getQty() != null)
            {
                totalQty = totalQty.add(d.getQty());
            }
        }
        
        order.setReceivedAmount(totalReceivedAmount);
        
        // 根据已收数量判断订单状态
        if (totalReceivedQty.compareTo(BigDecimal.ZERO) > 0)
        {
            if (totalReceivedQty.compareTo(totalQty) >= 0)
            {
                // 全部到货
                order.setStatus("5"); // 已完成
            }
            else
            {
                // 部分到货
                order.setStatus("4"); // 部分到货
            }
        }
        else
        {
            // 已收数量回退为0，回退订单状态为已发货
            order.setStatus("3"); // 已发货
        }
        
        return pmsPurchaseOrderMapper.updatePurchaseOrder(order);
    }

    /**
     * 采购订单冲红（红字反冲，参考销售开单冲红）：
     * 原单保留不动，生成镜像负数入库单，库存按批次回退，供应商应付冲减，
     * 关联收货单作废，订单明细已收数量清零，订单回到已下单状态可重新收货。
     */
    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> redReverseOrder(Long orderId, String redReason)
    {
        String operName = SecurityUtils.getUsername();
        if (StringUtils.isEmpty(redReason))
        {
            throw new ServiceException("冲红原因不能为空");
        }
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("采购订单不存在");
        }
        // 只有部分到货(4)或已完成(5)的订单才能冲红；已下单未入库的直接作废/改单即可
        if (!"4".equals(order.getStatus()) && !"5".equals(order.getStatus()))
        {
            throw new ServiceException("只有部分到货或已完成（已有入库）的采购订单才能冲红");
        }
        // 存在进行中的收货单时禁止冲红，避免收货入库与冲红重复记账
        if (pmsReceiveMapper.selectInProgressReceiveOrderIds().contains(orderId))
        {
            throw new ServiceException("该订单存在进行中的收货单（待验收/待审核/已驳回），请先完成或作废后再冲红");
        }
        // 存在有效采购退货单时禁止冲红，避免退货出库与冲红重复扣减库存
        if (pmsPurchaseOrderMapper.countValidReturnByOrderId(orderId) > 0)
        {
            throw new ServiceException("该订单存在采购退货单，退货与冲红不能同时进行；如需更正请先处理退货单");
        }

        // 1. 定位关联的已完成入库单（经收货验收生成）
        List<Map<String, Object>> inbounds = pmsPurchaseOrderMapper.selectInboundOrdersByOrderId(orderId);
        if (inbounds == null || inbounds.isEmpty())
        {
            throw new ServiceException("该订单没有已完成的入库记录，无需冲红");
        }

        // 2. 逐张原入库单生成镜像负数红字入库单 + 库存按批次回退
        List<String> redNos = new java.util.ArrayList<>();
        for (Map<String, Object> ib : inbounds)
        {
            String origNo = String.valueOf(ib.get("orderNo"));
            Long warehouseId = Long.valueOf(String.valueOf(ib.get("warehouseId")));
            List<Map<String, Object>> details = pmsPurchaseOrderMapper.selectInboundDetailsForRed(Long.valueOf(String.valueOf(ib.get("orderId"))));
            if (details == null || details.isEmpty())
            {
                continue;
            }
            // 2.1 红字入库单（负数镜像，摘要标注【红字反冲】+ 原单号）
            pmsPurchaseOrderMapper.insertRedInboundHead(origNo,
                "【红字反冲】原入库单：" + origNo + "；冲红原因：" + redReason, operName);
            Long redId = pmsPurchaseOrderMapper.selectInboundIdByNo(origNo + "-R");
            if (redId != null)
            {
                pmsPurchaseOrderMapper.insertRedInboundDetails(redId, Long.valueOf(String.valueOf(ib.get("orderId"))), operName);
            }
            // 2.2 库存按批次回退（原批次行不在则插入负数行）
            for (Map<String, Object> d : details)
            {
                Long materialId = Long.valueOf(String.valueOf(d.get("materialId")));
                String batchNo = d.get("batchNo") != null ? String.valueOf(d.get("batchNo")) : "";
                BigDecimal qty = new BigDecimal(String.valueOf(d.get("qty")));
                if (qty.compareTo(BigDecimal.ZERO) == 0)
                {
                    continue;
                }
                int reversed = pmsPurchaseOrderMapper.reverseStock(materialId, warehouseId, batchNo, qty.negate(), operName);
                if (reversed < 1)
                {
                    pmsPurchaseOrderMapper.reverseStockInsert(materialId, warehouseId, batchNo, qty.negate(), operName);
                }
                pmsPurchaseOrderMapper.insertRedInventoryLog(materialId, warehouseId, batchNo, qty,
                    origNo, operName, "采购冲红入库回退");
            }
            // 2.3 原入库单标记已冲红（防重复冲红）
            pmsPurchaseOrderMapper.markInboundReversed(origNo);
            redNos.add(origNo + "-R");
        }
        if (redNos.isEmpty())
        {
            throw new ServiceException("没有可冲红的入库单");
        }

        // 3. 作废关联收货单（软删 + 备注标注），防止已收数量重复回退
        pmsPurchaseOrderMapper.cancelReceivesByOrderId(orderId, redReason, operName);

        // 4. 订单明细已收数量清零，状态回到已下单（可重新收货更正）
        pmsPurchaseOrderMapper.resetOrderDetailReceived(orderId);
        PmsPurchaseOrder orderUpdate = new PmsPurchaseOrder();
        orderUpdate.setOrderId(orderId);
        orderUpdate.setStatus("3");
        orderUpdate.setReceivedAmount(BigDecimal.ZERO);
        orderUpdate.setUpdateBy(operName);
        pmsPurchaseOrderMapper.updatePurchaseOrder(orderUpdate);

        // 5. 供应商应付冲减（按原记账金额负数冲销）
        BigDecimal apAmount = pmsPurchaseOrderMapper.selectApAmountByRefNo(order.getOrderNo());
        if (order.getSupplierId() != null && apAmount != null && apAmount.compareTo(BigDecimal.ZERO) > 0)
        {
            pmsPurchaseOrderMapper.insertApNegative(order.getSupplierId(), "purchase_reverse",
                order.getOrderNo(), apAmount.negate(), "采购冲红应付冲减", operName);
        }

        // 6. 消息通知
        messageHelper.sendMessage(
            "采购订单" + order.getOrderNo() + "已冲红",
            "冲红单：" + String.join("、", redNos) + "，冲红原因：" + redReason
                + "，库存已回退，应付已冲减，订单回到已下单状态可重新收货",
            "1",   // 系统通知
            "2",   // 重要
            "pms",
            orderId,
            "/pms/contract/order?id=" + orderId,
            "pms:order:list",
            null,
            "采购订单"
        );

        Map<String, Object> result = new HashMap<>();
        result.put("redInboundNos", String.join("、", redNos));
        result.put("orderNo", order.getOrderNo());
        result.put("orderStatus", "3");
        result.put("message", "冲红成功，库存已回退，订单回到已下单状态");
        return result;
    }

    /**
     * 采购订单一键入库（参考销售开单出库）：
     * 按明细直接入库指定仓库（空批次行），累加已收数量并刷新订单状态（4部分到货/5已完成），
     * 生成一张已完成状态的采购入库单，可在入库单列表追溯。
     */
    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> stockInOrder(Long orderId, Long warehouseId, List<Map<String, Object>> reqItems)
    {
        String operName = SecurityUtils.getUsername();
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("采购订单不存在");
        }
        if (!"3".equals(order.getStatus()) && !"4".equals(order.getStatus()))
        {
            throw new ServiceException("只有已下单或部分到货的采购订单才能一键入库");
        }
        if (warehouseId == null)
        {
            throw new ServiceException("入库仓库不能为空");
        }

        // 本次入库数量 detailId -> quantity；为空表示按剩余数量全量入库（兼容旧调用）
        Map<Long, BigDecimal> reqMap = new HashMap<>();
        if (reqItems != null)
        {
            for (Map<String, Object> it : reqItems)
            {
                if (it == null || it.get("itemId") == null || it.get("quantity") == null) { continue; }
                Long detailId = Long.valueOf(String.valueOf(it.get("itemId")));
                BigDecimal qty = new BigDecimal(String.valueOf(it.get("quantity")));
                if (qty.compareTo(BigDecimal.ZERO) > 0) { reqMap.put(detailId, qty); }
            }
        }
        boolean partialMode = !reqMap.isEmpty();

        List<PmsPurchaseOrderDetail> allItems = pmsPurchaseOrderMapper.selectOrderDetailByOrderId(orderId);
        if (allItems == null || allItems.isEmpty())
        {
            throw new ServiceException("采购订单明细为空，无法入库");
        }
        BigDecimal totalQty = BigDecimal.ZERO;
        List<PmsPurchaseOrderDetail> pending = new java.util.ArrayList<>();
        for (PmsPurchaseOrderDetail src : allItems)
        {
            BigDecimal ordered = src.getQty() == null ? BigDecimal.ZERO : src.getQty();
            BigDecimal received = src.getReceivedQty() == null ? BigDecimal.ZERO : src.getReceivedQty();
            BigDecimal left = ordered.subtract(received);
            if (left.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            BigDecimal thisQty = partialMode ? reqMap.get(src.getDetailId()) : left;
            if (thisQty == null || thisQty.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            if (thisQty.compareTo(left) > 0)
            {
                throw new ServiceException("入库数量不能超过可入库数量：" + (src.getMaterialName() != null ? src.getMaterialName() : String.valueOf(src.getDetailId())));
            }
            pending.add(src);
            totalQty = totalQty.add(thisQty);
        }
        if (pending.isEmpty())
        {
            throw new ServiceException(partialMode ? "请填写有效的本次入库数量" : "该订单明细已全部入库，请勿重复入库");
        }
        if (partialMode && pending.size() < reqMap.size())
        {
            throw new ServiceException("存在无效的入库明细，请核对本次入库数量");
        }

        // 生成已完成入库单（货已入库，可在入库单列表追溯）
        String inboundNo = mkNumberRuleService.generateNumber("wms_inbound");
        pmsPurchaseOrderMapper.insertFastInboundHead(inboundNo, warehouseId, totalQty,
                "采购订单一键入库，关联订单：" + order.getOrderNo(), operName);
        Long inboundId = pmsPurchaseOrderMapper.selectInboundIdByNo(inboundNo);

        for (PmsPurchaseOrderDetail d : pending)
        {
            BigDecimal ordered = d.getQty() == null ? BigDecimal.ZERO : d.getQty();
            BigDecimal received = d.getReceivedQty() == null ? BigDecimal.ZERO : d.getReceivedQty();
            BigDecimal thisQty = partialMode ? reqMap.get(d.getDetailId()) : ordered.subtract(received);
            // 库存增加（空批次行，无行则插入）
            int added = pmsPurchaseOrderMapper.addStock(d.getMaterialId(), warehouseId, "", thisQty, operName);
            if (added < 1)
            {
                pmsPurchaseOrderMapper.addStockInsert(d.getMaterialId(), warehouseId, "", thisQty, operName);
            }
            pmsPurchaseOrderMapper.insertPurchaseInventoryLog(d.getMaterialId(), warehouseId, "",
                    "purchase_in", thisQty, "pms_order", inboundNo, operName, "采购订单一键入库");
            if (inboundId != null)
            {
                pmsPurchaseOrderMapper.insertFastInboundDetail(inboundId, d.getMaterialId(), d.getMaterialCode(),
                        d.getMaterialName(), d.getSpecModel(), d.getUnit(), thisQty, d.getUnitPrice(), operName);
            }
            // 累加已收数量并刷新订单状态（4部分到货/5已完成）
            updateOrderReceivedQty(orderId, d.getDetailId(), thisQty, thisQty.multiply(d.getUnitPrice() == null ? BigDecimal.ZERO : d.getUnitPrice()));
        }

        PmsPurchaseOrder after = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        Map<String, Object> result = new HashMap<>();
        result.put("inboundNo", inboundNo);
        result.put("orderNo", order.getOrderNo());
        result.put("orderStatus", after != null ? after.getStatus() : null);
        result.put("totalQty", totalQty);
        result.put("message", "一键入库成功，货已入所选仓库");
        return result;
    }
}
