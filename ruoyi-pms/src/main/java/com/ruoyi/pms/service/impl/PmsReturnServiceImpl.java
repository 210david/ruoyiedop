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
import com.ruoyi.mk.config.MkStockPolicy;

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
    private IWmsOutboundOrderService wmsOutboundOrderService;

    @Autowired
    private IWmsInboundOrderService wmsInboundOrderService;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private IMkApprovalSwitchService mkApprovalSwitchService;

    @Autowired
    private MkStockPolicy mkStockPolicy;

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

        // 审批通过后，自动生成退货出库单
        String outboundOrderNo = null;
        String outboundOrderError = null;
        if ("2".equals(status))
        {
            try
            {
                WmsOutboundOrder outboundOrder = createReturnOutboundOrder(pmsReturn);
                if (outboundOrder != null)
                {
                    outboundOrderNo = outboundOrder.getOrderNo();
                    // 将出库单ID写入退货单
                    PmsReturn updateReturn = new PmsReturn();
                    updateReturn.setReturnId(returnId);
                    updateReturn.setOutboundOrderId(outboundOrder.getOrderId());
                    pmsReturnMapper.updateReturn(updateReturn);
                }
            }
            catch (ServiceException e)
            {
                outboundOrderError = e.getMessage();
                System.err.println("退货单 " + pmsReturn.getReturnNo() + " 审批通过后生成出库单失败：" + e.getMessage());
            }
        }
        result.put("outboundOrderNo", outboundOrderNo);
        result.put("outboundOrderError", outboundOrderError);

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
            if (mkStockPolicy.isCheckStock())
            {
                throw new ServiceException("物料【" + (StringUtils.isNotEmpty(d.getMaterialName()) ? d.getMaterialName() : String.valueOf(d.getMaterialId()))
                        + "】可用库存不足（可用 " + availableTotal.toPlainString()
                        + "，需 " + d.getQty().toPlainString() + "），已开启库存严格校验（mk.stock.checkStock=true）");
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

    /**
     * 退货审批通过后，自动生成WMS退货出库单
     * @return 生成的出库单对象，如果未生成则返回null
     */
    private WmsOutboundOrder createReturnOutboundOrder(PmsReturn pmsReturn)
    {
        List<PmsReturnDetail> details = pmsReturnMapper.selectReturnDetailByReturnId(pmsReturn.getReturnId());
        if (details == null || details.isEmpty())
        {
            return null;
        }
        Long warehouseId = null;
        if (pmsReturn.getReceiveId() != null)
        {
            PmsReceive receive = pmsReceiveMapper.selectReceiveById(pmsReturn.getReceiveId());
            if (receive != null)
            {
                warehouseId = receive.getWarehouseId();
            }
        }
        if (warehouseId == null)
        {
            throw new ServiceException("退货单关联的收货单未设置入库仓库，无法自动生成退货出库单");
        }
        for (PmsReturnDetail d : details)
        {
            if (d.getMaterialId() == null)
            {
                throw new ServiceException("退货明细中存在未关联物料的记录，无法生成出库单");
            }
        }
        WmsOutboundOrder outbound = new WmsOutboundOrder();
        outbound.setOrderType("3");
        outbound.setWarehouseId(warehouseId);
        outbound.setStatus("0");
        outbound.setOutboundDate(new Date());
        // 将关联的入库单号写入备注，供出库提交校验时提示
        String remark = "退货单 " + pmsReturn.getReturnNo() + " 审批通过自动生成";
        if (pmsReturn.getReceiveId() != null)
        {
            PmsReceive receive = pmsReceiveMapper.selectReceiveById(pmsReturn.getReceiveId());
            if (receive != null && receive.getInboundOrderId() != null)
            {
                WmsInboundOrder inboundOrder = wmsInboundOrderService.selectInboundOrderById(receive.getInboundOrderId());
                if (inboundOrder != null)
                {
                    remark += "，关联入库单号：" + inboundOrder.getOrderNo();
                }
            }
        }
        outbound.setRemark(remark);
        outbound.setCreateBy(SecurityUtils.getUsername());
        List<WmsOutboundOrderDetail> outboundDetails = new java.util.ArrayList<>();
        for (PmsReturnDetail d : details)
        {
            WmsOutboundOrderDetail od = new WmsOutboundOrderDetail();
            od.setMaterialId(d.getMaterialId());
            od.setMaterialCode(d.getMaterialCode());
            od.setMaterialName(d.getMaterialName());
            od.setSpecModel(d.getSpecModel());
            od.setUnit(d.getUnit());
            od.setPlanQty(d.getQty());
            outboundDetails.add(od);
        }
        outbound.setDetailList(outboundDetails);
        wmsOutboundOrderService.insertOutboundOrder(outbound);
        return outbound;
    }
}
