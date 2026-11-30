package com.ruoyi.pms.service.impl;

import com.ruoyi.common.annotation.DataScope;
import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.pms.domain.PmsReturn;
import com.ruoyi.pms.domain.PmsReturnDetail;
import com.ruoyi.pms.domain.PmsReturnAuditLog;
import com.ruoyi.pms.mapper.PmsReturnMapper;
import com.ruoyi.pms.mapper.PmsReturnAuditLogMapper;
import com.ruoyi.pms.mapper.PmsReceiveMapper;
import com.ruoyi.pms.mapper.PmsPurchaseOrderMapper;
import com.ruoyi.pms.domain.PmsPurchaseOrder;
import com.ruoyi.pms.domain.PmsReceive;
import com.ruoyi.pms.service.IPmsReturnService;
import com.ruoyi.pms.mapper.PmsPaymentPlanMapper;
import com.ruoyi.wms.domain.WmsOutboundOrder;
import com.ruoyi.wms.domain.WmsOutboundOrderDetail;
import com.ruoyi.wms.domain.WmsInboundOrder;
import com.ruoyi.wms.service.IWmsOutboundOrderService;
import com.ruoyi.wms.service.IWmsInboundOrderService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mk.service.IMkApprovalSwitchService;
import com.ruoyi.mk.config.StockPolicy;

/**
 * 退货 Service实现
 *
 * @author ruoyi
 */
@Service
public class PmsReturnServiceImpl implements IPmsReturnService
{
    @Autowired
    private PmsReturnMapper pmsReturnMapper;

    @Autowired
    private PmsReturnAuditLogMapper pmsReturnAuditLogMapper;

    @Autowired
    private PmsReceiveMapper pmsReceiveMapper;

    @Autowired
    private PmsPurchaseOrderMapper pmsPurchaseOrderMapper;

    @Autowired
    private IWmsOutboundOrderService wmsOutboundOrderService;

    @Autowired
    private IWmsInboundOrderService wmsInboundOrderService;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private IMkApprovalSwitchService mkApprovalSwitchService;

    @Autowired
    private StockPolicy stockPolicy;

    @Autowired
    private PmsPaymentPlanMapper pmsPaymentPlanMapper;

    @Override
    @DataScope(deptAlias = "pms_return")
    public List<PmsReturn> selectReturnList(PmsReturn pmsReturn)
    {
        return pmsReturnMapper.selectReturnList(pmsReturn);
    }

    @Override
    public PmsReturn selectReturnById(Long returnId)
    {
        PmsReturn pmsReturn = pmsReturnMapper.selectReturnById(returnId);
        if (pmsReturn != null)
        {
            pmsReturn.setDetailList(pmsReturnMapper.selectReturnDetailByReturnId(returnId));
            pmsReturn.setAuditLogList(pmsReturnAuditLogMapper.selectAuditLogByReturnId(returnId));
            // 关联查询出库单号
            if (pmsReturn.getOutboundOrderId() != null)
            {
                WmsOutboundOrder outboundOrder = wmsOutboundOrderService.selectOutboundOrderById(pmsReturn.getOutboundOrderId());
                if (outboundOrder != null)
                {
                    pmsReturn.setOutboundOrderNo(outboundOrder.getOrderNo());
                }
            }
        }
        return pmsReturn;
    }

    @Override
    public List<Long> selectInProgressReturnOrderIds()
    {
        return pmsReturnMapper.selectInProgressReturnOrderIds();
    }

    @Override
    public int countInProgressReturnByReceiveId(Long receiveId)
    {
        return pmsReturnMapper.countInProgressReturnByReceiveId(receiveId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertReturn(PmsReturn pmsReturn)
    {
        // 退货前提校验：必须先完成入库（货已入仓）才允许退货，避免"未入库先退货"造成负库存
        if (pmsReturn.getOrderId() == null)
        {
            throw new ServiceException("退货必须关联采购订单");
        }
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(pmsReturn.getOrderId());
        if (order == null)
        {
            throw new ServiceException("采购订单不存在，无法发起退货");
        }
        // 订单状态须为「部分到货(4)」或「已完成(5)」；草稿/待审批/已下单/已作废/已驳回均视为尚未入库
        if (!"4".equals(order.getStatus()) && !"5".equals(order.getStatus()))
        {
            throw new ServiceException("该采购订单尚未入库，只有在一键入库或收货验收入库后才能发起退货");
        }
        // 收货单入口：必须先完成入库（已入库3或已关联入库单），避免"未入库先退货"造成负库存
        if (pmsReturn.getReceiveId() != null)
        {
            PmsReceive receive = pmsReceiveMapper.selectReceiveById(pmsReturn.getReceiveId());
            if (receive == null)
            {
                throw new ServiceException("收货单不存在，无法发起退货");
            }
            if (receive.getInboundOrderId() == null && !"3".equals(receive.getStatus()))
            {
                throw new ServiceException("该收货单尚未入库，不能发起退货，请先在进货开单完成「一键入库」");
            }
        }
        // 退货原因必填
        if (StringUtils.isEmpty(pmsReturn.getReason()))
        {
            throw new ServiceException("退货原因不能为空");
        }
        // 退货日期默认取当前日期
        if (pmsReturn.getReturnDate() == null)
        {
            pmsReturn.setReturnDate(new Date());
        }

        // 退货重复性校验（双轨维度）：
        // 1) 收货单入口（receiveId 非空，收货验收页发起）：按收货单维度校验。
        //    一个采购订单可分批多次收货，各收货单的不合格品可各自独立退货，
        //    因此仅限制"同一收货单"不允许并行存在进行中的退货单（草稿0/待审批1/已审批2/已驳回5）。
        // 2) 订单直连入口（receiveId 为空，退货管理页手工发起）：保留订单维度校验，
        //    防止对同一订单手工重复发起退货。
        if (pmsReturn.getReceiveId() != null)
        {
            if (pmsReturnMapper.countInProgressReturnByReceiveId(pmsReturn.getReceiveId()) > 0)
            {
                throw new ServiceException("该收货单已存在进行中的退货单（草稿/待审批/已审批/已驳回），请先完成或作废该退货单后再发起新的退货");
            }
        }
        else if (pmsReturn.getOrderId() != null)
        {
            List<Long> inProgressOrderIds = pmsReturnMapper.selectInProgressReturnOrderIds();
            if (inProgressOrderIds != null && inProgressOrderIds.contains(pmsReturn.getOrderId()))
            {
                throw new ServiceException("该采购订单已有进行中的退货单（草稿/待审批/已审批/已驳回），请先完成或作废该退货单后再发起新的退货");
            }
        }
        if (StringUtils.isEmpty(pmsReturn.getReturnNo()))
        {
            pmsReturn.setReturnNo(mkNumberRuleService.generateNumber("pms_return"));
        }
        pmsReturn.setDelFlag("0");
        if (pmsReturn.getStatus() == null)
        {
            pmsReturn.setStatus("0");
        }
        // 计算总数量和总金额
        BigDecimal totalQty = BigDecimal.ZERO;
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (pmsReturn.getDetailList() != null)
        {
            for (PmsReturnDetail d : pmsReturn.getDetailList())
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
                d.setDelFlag("0");
            }
        }
        pmsReturn.setTotalQty(totalQty);
        pmsReturn.setTotalAmount(totalAmount);
        int rows = pmsReturnMapper.insertReturn(pmsReturn);
        // 插入明细
        if (pmsReturn.getDetailList() != null)
        {
            for (PmsReturnDetail d : pmsReturn.getDetailList())
            {
                d.setReturnId(pmsReturn.getReturnId());
                d.setDelFlag("0");
                pmsReturnMapper.insertReturnDetail(d);
            }
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateReturn(PmsReturn pmsReturn)
    {
        // 驳回状态修改后重置为待审批，清空审核信息（审核日志保留）
        PmsReturn existing = pmsReturnMapper.selectReturnById(pmsReturn.getReturnId());
        if (existing != null && "5".equals(existing.getStatus()))
        {
            pmsReturn.setStatus("1");
            pmsReturn.setAuditBy(null);
            pmsReturn.setAuditTime(null);
            pmsReturn.setAuditOpinion(null);
        }
        // 删除旧明细，重新插入
        pmsReturnMapper.deleteReturnDetailByReturnId(pmsReturn.getReturnId());
        BigDecimal totalQty = BigDecimal.ZERO;
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (pmsReturn.getDetailList() != null)
        {
            for (PmsReturnDetail d : pmsReturn.getDetailList())
            {
                d.setReturnId(pmsReturn.getReturnId());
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
                pmsReturnMapper.insertReturnDetail(d);
            }
        }
        pmsReturn.setTotalQty(totalQty);
        pmsReturn.setTotalAmount(totalAmount);
        return pmsReturnMapper.updateReturn(pmsReturn);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteReturnByIds(Long[] returnIds)
    {
        return pmsReturnMapper.deleteReturnByIds(returnIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int submitReturn(Long returnId)
    {
        PmsReturn pmsReturn = pmsReturnMapper.selectReturnById(returnId);
        if (pmsReturn == null)
        {
            throw new ServiceException("退货单不存在");
        }
        if (!("0".equals(pmsReturn.getStatus()) || "5".equals(pmsReturn.getStatus())))
        {
            throw new ServiceException("只有草稿或已驳回状态的退货单才能提交审批");
        }
        pmsReturn.setStatus("1"); // 待审批
        pmsReturn.setUpdateBy(SecurityUtils.getUsername());
        int rows = pmsReturnMapper.updateReturn(pmsReturn);
        // 审批开关关闭时，系统自动审批通过并生成退货出库单（仿营销模块）
        if (!mkApprovalSwitchService.isEnabled("pms_return_audit"))
        {
            auditReturn(returnId, "2", IMkApprovalSwitchService.AUTO_AUDIT_OPINION);
            return rows;
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public java.util.Map<String, Object> auditReturn(Long returnId, String status, String auditOpinion)
    {
        java.util.Map<String, Object> result = new java.util.HashMap<>();
        PmsReturn pmsReturn = pmsReturnMapper.selectReturnById(returnId);
        if (pmsReturn == null)
        {
            throw new ServiceException("退货单不存在");
        }
        if (!"1".equals(pmsReturn.getStatus()))
        {
            throw new ServiceException("只有待审批状态的退货单才能审批");
        }
        if (!("2".equals(status) || "5".equals(status)))
        {
            throw new ServiceException("审批状态不合法");
        }
        pmsReturn.setStatus(status);
        pmsReturn.setAuditBy(SecurityUtils.getUsername());
        pmsReturn.setAuditTime(new Date());
        pmsReturn.setAuditOpinion(auditOpinion);
        pmsReturn.setUpdateBy(SecurityUtils.getUsername());
        int rows = pmsReturnMapper.updateReturn(pmsReturn);
        result.put("rows", rows);

        // 写入审核日志
        PmsReturnAuditLog auditLog = new PmsReturnAuditLog();
        auditLog.setReturnId(returnId);
        auditLog.setAuditBy(SecurityUtils.getUsername());
        auditLog.setAuditRemark(auditOpinion);
        if ("2".equals(status))
        {
            auditLog.setAuditAction("1");
        }
        else
        {
            auditLog.setAuditAction("2");
        }
        try
        {
            pmsReturnAuditLogMapper.insertAuditLog(auditLog);
        }
        catch (Exception e)
        {
            System.err.println("写入退货审核日志失败：" + e.getMessage());
        }

        // 退货出库统一走「一键退货出库」；审批通过不再自动生成出库单，避免与一键出库重复扣减库存
        result.put("outboundOrderNo", null);
        result.put("outboundOrderError", null);

        // 退货审批通过后，同步采购订单付款计划的退货冲减金额，并按净应付重算付款状态（参考营销收款计划联动）
        if ("2".equals(status) && pmsReturn.getOrderId() != null)
        {
            pmsPaymentPlanMapper.syncReturnAmountByOrderId(pmsReturn.getOrderId());
            pmsPaymentPlanMapper.refreshPaymentStatusByOrderId(pmsReturn.getOrderId());
        }
        return result;
    }

    /**
     * 采购退货一键出库（参考销售退货一键入库）：
     * FEFO 扣减指定仓库库存（负库存政策：开启严格校验时不足拦截），完成关联出库单（或补建已完成出库单），
     * 退货单转为已退货(3)，并同步付款计划退货冲减。
     */
    @Override
    @Transactional(rollbackFor = Exception.class)
    public java.util.Map<String, Object> stockOutReturn(Long returnId, Long warehouseId)
    {
        String operName = SecurityUtils.getUsername();
        PmsReturn pmsReturn = pmsReturnMapper.selectReturnById(returnId);
        if (pmsReturn == null)
        {
            throw new ServiceException("退货单不存在");
        }
        if (!"2".equals(pmsReturn.getStatus()))
        {
            throw new ServiceException("只有已审批状态的退货单才能一键退货出库");
        }
        List<PmsReturnDetail> details = pmsReturnMapper.selectReturnDetailByReturnId(returnId);
        if (details == null || details.isEmpty())
        {
            throw new ServiceException("退货单明细为空，无法出库");
        }
        for (PmsReturnDetail d : details)
        {
            if (d.getMaterialId() == null)
            {
                throw new ServiceException("退货明细中存在未关联物料的记录，无法出库");
            }
            if (d.getQty() == null || d.getQty().compareTo(BigDecimal.ZERO) <= 0)
            {
                throw new ServiceException("退货明细数量必须大于 0：" + (d.getMaterialName() != null ? d.getMaterialName() : String.valueOf(d.getDetailId())));
            }
        }
        // 幂等校验：关联出库单已提交/拣货/完成（库存可能已锁定或扣减）时禁止再次一键出库，避免重复扣库存
        if (pmsReturn.getOutboundOrderId() != null)
        {
            WmsOutboundOrder linkedOutbound = wmsOutboundOrderService.selectOutboundOrderById(pmsReturn.getOutboundOrderId());
            if (linkedOutbound != null && !"0".equals(linkedOutbound.getStatus()) && !"4".equals(linkedOutbound.getStatus()))
            {
                throw new ServiceException("该退货单关联出库单【" + linkedOutbound.getOrderNo() + "】已提交或已出库，库存可能已锁定/扣减，不能重复一键出库；如需继续请在WMS中处理该出库单");
            }
        }
        // 仓库未指定时取关联收货单仓库
        if (warehouseId == null && pmsReturn.getReceiveId() != null)
        {
            PmsReceive receive = pmsReceiveMapper.selectReceiveById(pmsReturn.getReceiveId());
            if (receive != null)
            {
                warehouseId = receive.getWarehouseId();
            }
        }
        if (warehouseId == null)
        {
            throw new ServiceException("请选择出库仓库");
        }

        BigDecimal totalQty = BigDecimal.ZERO;
        for (PmsReturnDetail d : details)
        {
            totalQty = totalQty.add(d.getQty());
            deductStockByFefo(pmsReturn.getReturnNo(), d, warehouseId, operName);
        }

        // 关联出库单：已存在且未完成则直接完成；不存在则补建已完成出库单
        String outboundNo = null;
        if (pmsReturn.getOutboundOrderId() != null)
        {
            WmsOutboundOrder outboundOrder = wmsOutboundOrderService.selectOutboundOrderById(pmsReturn.getOutboundOrderId());
            if (outboundOrder != null && !"3".equals(outboundOrder.getStatus()))
            {
                // 指定的出库仓库与出库单头仓库不一致时（用户在退货出库弹窗另选了仓库），
                // 同步单头仓库为实际扣减仓库，避免单据仓库与库存流水仓库对不上
                if (warehouseId != null && !warehouseId.equals(outboundOrder.getWarehouseId()))
                {
                    pmsReturnMapper.updateOutboundWarehouse(pmsReturn.getOutboundOrderId(), warehouseId, operName);
                }
                pmsReturnMapper.completeOutboundOrderDetails(pmsReturn.getOutboundOrderId());
                pmsReturnMapper.completeOutboundOrder(pmsReturn.getOutboundOrderId(), operName);
            }
            outboundNo = outboundOrder != null ? outboundOrder.getOrderNo() : null;
        }
        if (outboundNo == null)
        {
            outboundNo = mkNumberRuleService.generateNumber("wms_outbound");
            pmsReturnMapper.insertReturnOutboundHead(outboundNo, warehouseId, totalQty,
                    "采购退货一键出库，关联退货单：" + pmsReturn.getReturnNo(), operName);
            Long outboundId = pmsReturnMapper.selectOutboundIdByNo(outboundNo);
            if (outboundId != null)
            {
                for (PmsReturnDetail d : details)
                {
                    pmsReturnMapper.insertReturnOutboundDetail(outboundId, d.getMaterialId(), d.getMaterialCode(),
                            d.getMaterialName(), d.getSpecModel(), d.getUnit(), d.getQty(), operName);
                }
                PmsReturn updateReturn = new PmsReturn();
                updateReturn.setReturnId(returnId);
                updateReturn.setOutboundOrderId(outboundId);
                pmsReturnMapper.updateReturn(updateReturn);
            }
        }

        // 退货单转为已退货
        PmsReturn statusUpdate = new PmsReturn();
        statusUpdate.setReturnId(returnId);
        statusUpdate.setStatus("3");
        statusUpdate.setUpdateBy(operName);
        pmsReturnMapper.updateReturn(statusUpdate);

        // 同步付款计划退货冲减（参考营销收款计划联动）
        if (pmsReturn.getOrderId() != null)
        {
            pmsPaymentPlanMapper.syncReturnAmountByOrderId(pmsReturn.getOrderId());
            pmsPaymentPlanMapper.refreshPaymentStatusByOrderId(pmsReturn.getOrderId());
        }

        java.util.Map<String, Object> result = new java.util.HashMap<>();
        result.put("returnNo", pmsReturn.getReturnNo());
        result.put("outboundNo", outboundNo);
        result.put("totalQty", totalQty);
        result.put("message", "一键退货出库成功，库存已按所选仓库扣减");
        return result;
    }

    /** 按批次扣减（FEFO 顺序扣正库存；负库存政策：不足部分无条件扣成负数，先出库后补货） */
    private void deductStockByFefo(String returnNo, PmsReturnDetail d, Long warehouseId, String operName)
    {
        BigDecimal remain = d.getQty();
        List<java.util.Map<String, Object>> batches = pmsReturnMapper.selectAvailableBatches(d.getMaterialId(), warehouseId);
        BigDecimal availableTotal = BigDecimal.ZERO;
        for (java.util.Map<String, Object> b : batches)
        {
            if (remain.compareTo(BigDecimal.ZERO) <= 0) { break; }
            BigDecimal available = new BigDecimal(String.valueOf(b.get("available")));
            availableTotal = availableTotal.add(available);
            if (available.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            BigDecimal take = available.min(remain);
            int updated = pmsReturnMapper.deductBatchStock((Long) b.get("inventoryId"), take, operName);
            if (updated > 0)
            {
                String batchNo = b.get("batchNo") != null ? String.valueOf(b.get("batchNo")) : "";
                pmsReturnMapper.insertReturnInventoryLog(d.getMaterialId(), warehouseId, batchNo,
                        "return_out", take, "pms_return", returnNo, operName, "采购退货一键出库");
                remain = remain.subtract(take);
            }
        }
        // 剩余部分走负库存：扣入空批次行（可扣成负数），无该行则插入负数行；关闭负库存时直接拦截
        if (remain.compareTo(BigDecimal.ZERO) > 0)
        {
            if (!stockPolicy.isAllowNegative(warehouseId))
            {
                throw new ServiceException("物料【" + (StringUtils.isNotEmpty(d.getMaterialName()) ? d.getMaterialName() : String.valueOf(d.getMaterialId()))
                        + "】可用库存不足（可用 " + availableTotal.toPlainString()
                        + "，需 " + d.getQty().toPlainString() + "），当前仓库不允许负库存（wms.stock.allowNegative=0）");
            }
            int updated = pmsReturnMapper.deductNegativeStock(d.getMaterialId(), warehouseId, remain, operName);
            if (updated < 1)
            {
                pmsReturnMapper.insertNegativeStock(d.getMaterialId(), warehouseId, remain, operName);
            }
            pmsReturnMapper.insertReturnInventoryLog(d.getMaterialId(), warehouseId, "",
                    "return_out", remain, "pms_return", returnNo, operName, "采购退货一键出库");
        }
    }

}
