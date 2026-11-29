package com.ruoyi.mk.service.impl;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.MkOrderReturn;
import com.ruoyi.mk.domain.MkPaymentPlan;
import com.ruoyi.mk.domain.MkPaymentRecord;
import com.ruoyi.mk.domain.MkSaleExchangeApproveLog;
import com.ruoyi.mk.domain.billing.ExchangeRefundRequest;
import com.ruoyi.mk.domain.billing.PurchaseBillingRequest;
import com.ruoyi.mk.domain.billing.SaleExchangeRequest;
import com.ruoyi.mk.mapper.MkOrderReturnMapper;
import com.ruoyi.mk.mapper.MkPaymentPlanMapper;
import com.ruoyi.mk.mapper.MkSaleExchangeApproveLogMapper;
import com.ruoyi.mk.mapper.MkTradeBillingMapper;
import com.ruoyi.mk.mapper.MkSupplierApMapper;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mk.service.IMkPaymentRecordService;
import com.ruoyi.mk.service.IMkTradeBillingService;

/**
 * 退货/换货/进货（一步式）Service 实现
 *
 * @author ruoyi
 */
@Service
public class MkTradeBillingServiceImpl implements IMkTradeBillingService
{
    @Autowired
    private MkTradeBillingMapper tradeMapper;

    @Autowired
    private com.ruoyi.mk.config.MkStockPolicy mkStockPolicy;

    @Autowired
    private IMkNumberRuleService numberRuleService;

    @Autowired
    private MkSupplierApMapper supplierApMapper;

    @Autowired
    private MkSaleExchangeApproveLogMapper exchangeApproveLogMapper;

    @Autowired
    private MkOrderReturnMapper mkOrderReturnMapper;

    @Autowired
    private com.ruoyi.mk.mapper.MkOrderMapper mkOrderMapper;

    @Autowired
    private MkPaymentPlanMapper mkPaymentPlanMapper;

    @Autowired
    private IMkPaymentRecordService mkPaymentRecordService;

    @Autowired
    private com.ruoyi.mk.service.IMkPaymentPlanService mkPaymentPlanService;

    @Autowired
    private com.ruoyi.mk.service.IMkApprovalSwitchService mkApprovalSwitchService;

    /** 已通过退货单退货入库（列表操作）：按本次数量入库，按累计剩余量置状态 5/6 */
    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> stockInReturn(Long returnId, Long warehouseId, List<Map<String, Object>> reqItems)
    {
        String operName = SecurityUtils.getUsername();
        MkOrderReturn ret = mkOrderReturnMapper.selectReturnById(returnId);
        if (ret == null)
        {
            throw new ServiceException("退货单不存在");
        }
        if (!"1".equals(ret.getReturnStatus()) && !"5".equals(ret.getReturnStatus()))
        {
            throw new ServiceException("只有已通过或部分退货入库的退货单才能入库");
        }
        if (warehouseId == null)
        {
            throw new ServiceException("收货仓库不能为空");
        }
        String returnNo = ret.getReturnNo();

        // 本次入库数量 itemId -> quantity；为空表示按剩余数量全量入库（兼容旧调用）
        Map<Long, BigDecimal> reqMap = new HashMap<>();
        if (reqItems != null)
        {
            for (Map<String, Object> it : reqItems)
            {
                if (it == null || it.get("itemId") == null || it.get("quantity") == null) { continue; }
                Long itemId = Long.valueOf(String.valueOf(it.get("itemId")));
                BigDecimal qty = new BigDecimal(String.valueOf(it.get("quantity")));
                if (qty.compareTo(BigDecimal.ZERO) > 0) { reqMap.put(itemId, qty); }
            }
        }
        boolean partialMode = !reqMap.isEmpty();

        List<Map<String, Object>> items = tradeMapper.selectReturnStockInItems(returnId);
        if (items == null || items.isEmpty())
        {
            throw new ServiceException("退货单无关联商品明细，无法入库（仅按订单退货支持入库）");
        }
        BigDecimal totalQty = BigDecimal.ZERO;
        BigDecimal inboundAmount = BigDecimal.ZERO;
        List<Map<String, Object>> inboundItems = new ArrayList<>();
        BigDecimal remainTotal = BigDecimal.ZERO;
        List<Long> used = new ArrayList<>();
        for (Map<String, Object> it : items)
        {
            Object mid = it.get("materialId");
            Object qtyObj = it.get("returnQty");
            Object iidObj = it.get("itemId");
            if (mid == null || qtyObj == null || iidObj == null) { continue; }
            Long itemId = Long.valueOf(String.valueOf(iidObj));
            BigDecimal returnQty = new BigDecimal(String.valueOf(qtyObj));
            Object stockedObj = it.get("stockInQty");
            BigDecimal stocked = stockedObj == null ? BigDecimal.ZERO : new BigDecimal(String.valueOf(stockedObj));
            BigDecimal left = returnQty.subtract(stocked);
            if (left.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            BigDecimal thisQty = partialMode ? reqMap.get(itemId) : left;
            if (thisQty == null || thisQty.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            if (thisQty.compareTo(left) > 0)
            {
                throw new ServiceException("入库数量不能超过可入库数量：" + String.valueOf(it.get("productName")));
            }
            Long materialId = Long.valueOf(String.valueOf(mid));
            int updated = tradeMapper.addStock(materialId, warehouseId, "", thisQty, operName);
            if (updated < 1)
            {
                tradeMapper.addStockInsert(materialId, warehouseId, "", thisQty, operName);
            }
            tradeMapper.insertInventoryLog(materialId, warehouseId, "", thisQty, returnNo, operName,
                    "return_in", partialMode ? "退货单部分入库" : "退货单入库");
            tradeMapper.updateReturnItemStockInQty(itemId, thisQty);
            BigDecimal unitPrice = it.get("unitPrice") == null ? BigDecimal.ZERO : new BigDecimal(String.valueOf(it.get("unitPrice")));
            inboundAmount = inboundAmount.add(thisQty.multiply(unitPrice));
            Map<String, Object> inboundItem = new HashMap<>();
            inboundItem.put("materialId", materialId);
            inboundItem.put("qty", thisQty);
            inboundItem.put("unitPrice", unitPrice);
            inboundItems.add(inboundItem);
            totalQty = totalQty.add(thisQty);
            remainTotal = remainTotal.add(left.subtract(thisQty));
            used.add(itemId);
        }
        if (totalQty.compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException(partialMode ? "请填写有效的本次入库数量" : "该退货单已全部入库，请勿重复操作");
        }
        if (partialMode && used.size() < reqMap.size())
        {
            throw new ServiceException("存在无效的入库明细，请核对本次入库数量");
        }
        String newStatus = remainTotal.compareTo(BigDecimal.ZERO) > 0 ? "5" : "6";
        tradeMapper.updateReturnStatus(returnId, newStatus);

        // 生成 WMS 入库单（状态=已完成），使退货入库可在入库单/入库作业中追溯
        String inboundNo = numberRuleService.generateNumber("wms_inbound");
        tradeMapper.insertInboundOrder(inboundNo, "2", warehouseId, totalQty, inboundAmount, operName,
                "销售退货入库，关联退货单：" + returnNo);
        Long inboundId = tradeMapper.selectInboundOrderIdByNo(inboundNo);
        for (Map<String, Object> inboundItem : inboundItems)
        {
            tradeMapper.insertInboundOrderDetail(inboundId,
                    Long.valueOf(String.valueOf(inboundItem.get("materialId"))),
                    (BigDecimal) inboundItem.get("qty"), (BigDecimal) inboundItem.get("unitPrice"), operName);
        }

        Map<String, Object> r = new HashMap<>();
        r.put("returnNo", returnNo);
        r.put("totalQty", totalQty);
        r.put("returnStatus", newStatus);
        r.put("message", "退货入库成功，货已入所选仓库");
        return r;
    }

    // ==================== 销售换货 ====================
    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> createSaleExchange(SaleExchangeRequest request)
    {
        String operName = SecurityUtils.getUsername();
        if (request.getCustomerId() == null || request.getOutWarehouseId() == null || request.getInWarehouseId() == null)
        {
            throw new ServiceException("客户与换回/换发仓库不能为空");
        }
        if ((request.getOutItems() == null || request.getOutItems().isEmpty())
                || (request.getInItems() == null || request.getInItems().isEmpty()))
        {
            throw new ServiceException("换回与换发明细均不能为空");
        }
        // 换回/换发明细校验（换发库存不足按负库存政策放行，先出货后补货）
        for (SaleExchangeRequest.ExchangeItem it : request.getOutItems())
        {
            if (it.getMaterialId() == null || it.getQuantity() == null || it.getQuantity() <= 0)
            {
                throw new ServiceException("换回明细的商品与数量必须有效");
            }
        }
        validateExchangeItems(request);
        BigDecimal outAmount = BigDecimal.ZERO;
        BigDecimal inAmount = BigDecimal.ZERO;
        for (SaleExchangeRequest.ExchangeItem it : request.getOutItems())
        {
            outAmount = outAmount.add((it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO).multiply(new BigDecimal(it.getQuantity())));
        }
        for (SaleExchangeRequest.ExchangeItem it : request.getInItems())
        {
            if (it.getMaterialId() == null || it.getQuantity() == null || it.getQuantity() <= 0)
            {
                throw new ServiceException("换发明细的商品与数量必须有效");
            }
            inAmount = inAmount.add((it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO).multiply(new BigDecimal(it.getQuantity())));
        }
        BigDecimal diff = inAmount.subtract(outAmount);

        String exchangeNo = numberRuleService.generateNumber("mk_sale_exchange");
        request.setExchangeNo(exchangeNo);
        request.setOutAmount(outAmount);
        request.setInAmount(inAmount);
        request.setDiffAmount(diff);
        request.setCreateBy(operName);
        tradeMapper.insertSaleExchange(request);
        Long exchangeId = tradeMapper.selectSaleExchangeIdByNo(exchangeNo);

        // 同步生成 WMS 出入库单：换回商品退回入库，换发商品发给客户出库
        BigDecimal outQty = BigDecimal.ZERO;
        for (SaleExchangeRequest.ExchangeItem it : request.getOutItems())
        {
            outQty = outQty.add(new BigDecimal(it.getQuantity()));
        }
        BigDecimal inQty = BigDecimal.ZERO;
        for (SaleExchangeRequest.ExchangeItem it : request.getInItems())
        {
            inQty = inQty.add(new BigDecimal(it.getQuantity()));
        }
        String inboundNo = numberRuleService.generateNumber("wms_inbound");
        tradeMapper.insertInboundOrder(inboundNo, "2", request.getOutWarehouseId(), outQty, outAmount, operName,
                "销售换货换回入库，关联换货单：" + exchangeNo);
        Long inboundId = tradeMapper.selectInboundOrderIdByNo(inboundNo);
        for (SaleExchangeRequest.ExchangeItem it : request.getOutItems())
        {
            tradeMapper.insertInboundOrderDetail(inboundId, it.getMaterialId(), new BigDecimal(it.getQuantity()),
                    it.getUnitPrice(), operName);
        }
        String outboundNo = numberRuleService.generateNumber("wms_outbound");
        tradeMapper.insertExchangeOutboundOrder(outboundNo, request.getInWarehouseId(), inQty, operName,
                "销售换货换发出库，关联换货单：" + exchangeNo);
        Long outboundId = tradeMapper.selectExchangeOutboundOrderIdByNo(outboundNo);
        for (SaleExchangeRequest.ExchangeItem it : request.getInItems())
        {
            tradeMapper.insertExchangeOutboundOrderDetail(outboundId, it.getMaterialId(), new BigDecimal(it.getQuantity()), operName);
        }

        // 换回入库（退回商品按「商品 + 仓库 + 空批次」聚合累加）
        for (SaleExchangeRequest.ExchangeItem it : request.getOutItems())
        {
            int updated = tradeMapper.addStock(it.getMaterialId(), request.getOutWarehouseId(), "", new BigDecimal(it.getQuantity()), operName);
            if (updated < 1)
            {
                tradeMapper.addStockInsert(it.getMaterialId(), request.getOutWarehouseId(), "", new BigDecimal(it.getQuantity()), operName);
            }
            tradeMapper.insertInventoryLog(it.getMaterialId(), request.getOutWarehouseId(), "", new BigDecimal(it.getQuantity()), exchangeNo, operName, "exchange_in", "销售换货换回入库");
            tradeMapper.insertSaleExchangeItem(exchangeId, "0", it.getMaterialId(), it.getQuantity(), it.getUnitPrice(), (it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO).multiply(new BigDecimal(it.getQuantity())));
        }
        // 换发出库（按批次扣减，负库存政策）
        for (SaleExchangeRequest.ExchangeItem it : request.getInItems())
        {
            deductStockForExchange(exchangeNo, it, request.getInWarehouseId(), operName);
            tradeMapper.insertSaleExchangeItem(exchangeId, "1", it.getMaterialId(), it.getQuantity(), it.getUnitPrice(), (it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO).multiply(new BigDecimal(it.getQuantity())));
        }

        Map<String, Object> r = new HashMap<>();
        r.put("exchangeNo", exchangeNo);
        r.put("outAmount", outAmount);
        r.put("inAmount", inAmount);
        r.put("diffAmount", diff);
        r.put("message", diff.compareTo(BigDecimal.ZERO) >= 0 ? "换货成功，差额 " + diff + " 应收" : "换货成功，差额 " + diff.abs() + " 应付");
        return r;
    }

    /** 换发出库（按批次扣减，负库存政策；不写明细行） */
    private void deductStockForExchange(String exchangeNo, SaleExchangeRequest.ExchangeItem it, Long warehouseId, String operName)
    {
        BigDecimal remain = new BigDecimal(it.getQuantity());
        List<Map<String, Object>> batches = tradeMapper.selectAvailableBatches(it.getMaterialId(), warehouseId);
        BigDecimal availableTotal = BigDecimal.ZERO;
        for (Map<String, Object> b : batches)
        {
            if (remain.compareTo(BigDecimal.ZERO) <= 0) { break; }
            BigDecimal available = new BigDecimal(String.valueOf(b.get("available")));
            availableTotal = availableTotal.add(available);
            if (available.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            BigDecimal take = available.min(remain);
            if (tradeMapper.deductBatchStock((Long) b.get("inventoryId"), take, operName) > 0)
            {
                String batchNo = b.get("batchNo") != null ? String.valueOf(b.get("batchNo")) : "";
                tradeMapper.insertInventoryLog(it.getMaterialId(), warehouseId, batchNo, take, exchangeNo, operName, "exchange_out", "销售换货换发出库");
                remain = remain.subtract(take);
            }
        }
        if (remain.compareTo(BigDecimal.ZERO) > 0)
        {
            if (mkStockPolicy.isCheckStock())
            {
                throw new ServiceException("物料ID【" + it.getMaterialId() + "】可用库存不足（可用 "
                        + availableTotal.toPlainString() + "，需 " + it.getQuantity() + "），已开启库存严格校验（mk.stock.checkStock=true），无法完成换货");
            }
            // 负库存政策（先出货后补货）：不足部分扣入空批次行（可扣成负数），无该行则插入负数行
            int updated = tradeMapper.deductNegativeStock(it.getMaterialId(), warehouseId, remain, operName);
            if (updated < 1)
            {
                tradeMapper.insertNegativeStock(it.getMaterialId(), warehouseId, remain, operName);
            }
            tradeMapper.insertInventoryLog(it.getMaterialId(), warehouseId, "", remain, exchangeNo, operName, "exchange_out", "销售换货换发出库（负库存欠货）");
        }
    }

    // ==================== 销售换货（订单驱动：草稿/审批/完成） ====================
    // 状态机：4=草稿 0=待审批 1=审批通过 3=已完成 2=已驳回

    private BigDecimal sumExchangeAmount(List<SaleExchangeRequest.ExchangeItem> items)
    {
        BigDecimal total = BigDecimal.ZERO;
        if (items == null) { return total; }
        for (SaleExchangeRequest.ExchangeItem it : items)
        {
            total = total.add((it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO)
                    .multiply(new BigDecimal(it.getQuantity() != null && it.getQuantity() > 0 ? it.getQuantity() : 0)));
        }
        return total;
    }

    private void validateExchangeItems(SaleExchangeRequest request)
    {
        if ((request.getOutItems() == null || request.getOutItems().isEmpty())
                || (request.getInItems() == null || request.getInItems().isEmpty()))
        {
            throw new ServiceException("换回与换发明细均不能为空");
        }
        for (SaleExchangeRequest.ExchangeItem it : request.getOutItems())
        {
            if (it.getMaterialId() == null || it.getQuantity() == null || it.getQuantity() <= 0)
            {
                throw new ServiceException("换回明细的商品与数量必须有效");
            }
        }
        for (SaleExchangeRequest.ExchangeItem it : request.getInItems())
        {
            if (it.getMaterialId() == null || it.getQuantity() == null || it.getQuantity() <= 0)
            {
                throw new ServiceException("换发明细的商品与数量必须有效");
            }
        }
        // 换回数量不能超过订单该商品的净可换数量（已发货 + 换发 - 已退 - 已换回）
        if (request.getOrderNo() != null && request.getOrderNo().length() > 0 && request.getOutItems() != null)
        {
            Long orderId = mkOrderMapper.selectOrderIdByNo(request.getOrderNo());
            if (orderId != null)
            {
                Map<Long, BigDecimal> outQtyMap = new HashMap<>();
                for (SaleExchangeRequest.ExchangeItem it : request.getOutItems())
                {
                    outQtyMap.merge(it.getMaterialId(), new BigDecimal(it.getQuantity()), BigDecimal::add);
                }
                for (Map.Entry<Long, BigDecimal> entry : outQtyMap.entrySet())
                {
                    BigDecimal canChange = mkOrderMapper.selectNetReturnableQty(orderId, entry.getKey());
                    if (canChange == null) { canChange = BigDecimal.ZERO; }
                    if (entry.getValue().compareTo(canChange) > 0)
                    {
                        throw new ServiceException("换回数量超出可换数量，最多可换 "
                                + canChange.stripTrailingZeros().toPlainString());
                    }
                }
            }
        }
    }

    private void insertExchangeItems(Long exchangeId, SaleExchangeRequest request)
    {
        for (SaleExchangeRequest.ExchangeItem it : request.getOutItems())
        {
            tradeMapper.insertSaleExchangeItem(exchangeId, "0", it.getMaterialId(), it.getQuantity(), it.getUnitPrice(),
                    (it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO).multiply(new BigDecimal(it.getQuantity())));
        }
        for (SaleExchangeRequest.ExchangeItem it : request.getInItems())
        {
            tradeMapper.insertSaleExchangeItem(exchangeId, "1", it.getMaterialId(), it.getQuantity(), it.getUnitPrice(),
                    (it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO).multiply(new BigDecimal(it.getQuantity())));
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> saveExchangeDraft(SaleExchangeRequest request)
    {
        String operName = SecurityUtils.getUsername();
        if (request.getCustomerId() == null || request.getOutWarehouseId() == null || request.getInWarehouseId() == null)
        {
            throw new ServiceException("客户与换回/换发仓库不能为空");
        }
        // 草稿允许明细未录完，但已录行的商品/数量须有效
        if (request.getOutItems() != null)
        {
            for (SaleExchangeRequest.ExchangeItem it : request.getOutItems())
            {
                if (it.getMaterialId() == null || it.getQuantity() == null || it.getQuantity() <= 0)
                {
                    throw new ServiceException("换回明细行的商品与数量必须有效");
                }
            }
        }
        if (request.getInItems() != null)
        {
            for (SaleExchangeRequest.ExchangeItem it : request.getInItems())
            {
                if (it.getMaterialId() == null || it.getQuantity() == null || it.getQuantity() <= 0)
                {
                    throw new ServiceException("换发明细行的商品与数量必须有效");
                }
            }
        }
        request.setOutAmount(sumExchangeAmount(request.getOutItems()));
        request.setInAmount(sumExchangeAmount(request.getInItems()));
        request.setDiffAmount(request.getInAmount().subtract(request.getOutAmount()));
        request.setCreateBy(operName);

        if (request.getExchangeId() == null)
        {
            // 新建草稿：生成单号，status=4，不过账
            String exchangeNo = numberRuleService.generateNumber("mk_sale_exchange");
            request.setExchangeNo(exchangeNo);
            tradeMapper.insertSaleExchangeDraft(request);
        }
        else
        {
            Map<String, Object> head = tradeMapper.selectSaleExchangeForSubmit(request.getExchangeId());
            String st = head == null ? null : String.valueOf(head.get("status"));
            if (!"4".equals(st) && !"2".equals(st))
            {
                throw new ServiceException("换货单不存在或当前状态不可修改（仅草稿、已驳回可编辑）");
            }
            request.setExchangeNo(String.valueOf(head.get("exchangeNo")));
            tradeMapper.updateSaleExchangeDraft(request);
            tradeMapper.deleteSaleExchangeItems(request.getExchangeId());
        }
        if (request.getOutItems() != null || request.getInItems() != null)
        {
            insertExchangeItems(request.getExchangeId(), request);
        }
        Map<String, Object> r = new HashMap<>();
        r.put("exchangeId", request.getExchangeId());
        r.put("exchangeNo", request.getExchangeNo());
        r.put("message", "草稿已保存");
        return r;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> submitExchangeDraft(Long exchangeId, SaleExchangeRequest request)
    {
        String operName = SecurityUtils.getUsername();
        Map<String, Object> head = tradeMapper.selectSaleExchangeForSubmit(exchangeId);
        if (head == null)
        {
            throw new ServiceException("换货单不存在");
        }
        String st = String.valueOf(head.get("status"));
        if (!"4".equals(st) && !"2".equals(st))
        {
            throw new ServiceException("仅草稿或已驳回状态的换货单可提交审批");
        }
        if ("1".equals(String.valueOf(head.get("isReversed"))))
        {
            throw new ServiceException("该单据已冲红，不能提交");
        }
        if (request.getCustomerId() == null || request.getOutWarehouseId() == null || request.getInWarehouseId() == null)
        {
            throw new ServiceException("客户与换回/换发仓库不能为空");
        }
        validateExchangeItems(request);

        BigDecimal outAmount = sumExchangeAmount(request.getOutItems());
        BigDecimal inAmount = sumExchangeAmount(request.getInItems());
        BigDecimal diff = inAmount.subtract(outAmount);
        String exchangeNo = String.valueOf(head.get("exchangeNo"));

        request.setExchangeId(exchangeId);
        request.setExchangeNo(exchangeNo);
        request.setOutAmount(outAmount);
        request.setInAmount(inAmount);
        request.setDiffAmount(diff);
        request.setCreateBy(operName);

        // 单头置待审批（不过账，过账由审批通过后执行）
        int updated = tradeMapper.submitSaleExchange(request);
        if (updated < 1)
        {
            throw new ServiceException("提交失败：换货单状态已变化，请刷新后重试");
        }
        // 明细重建
        tradeMapper.deleteSaleExchangeItems(exchangeId);
        insertExchangeItems(exchangeId, request);
        // 写入审批记录（提交审批）
        insertExchangeApproveLog(exchangeId, "1", "提交审批", operName);

        // 审批开关关闭时：直接复用审批逻辑自动通过（写审批日志，单据可直接一键出入库）
        String message = "已提交审批，审批通过后自动生成出库与入库单";
        if (!mkApprovalSwitchService.isEnabled("mk_sale_exchange"))
        {
            approveExchange(exchangeId, true, com.ruoyi.mk.service.IMkApprovalSwitchService.AUTO_AUDIT_OPINION);
            message = "已提交并自动审批通过，可在列表执行一键换货";
        }

        Map<String, Object> r = new HashMap<>();
        r.put("exchangeId", exchangeId);
        r.put("exchangeNo", exchangeNo);
        r.put("outAmount", outAmount);
        r.put("inAmount", inAmount);
        r.put("diffAmount", diff);
        r.put("message", message);
        return r;
    }

    /** 写换货审批日志 */
    private void insertExchangeApproveLog(Long exchangeId, String actionType, String opinion, String operName)
    {
        MkSaleExchangeApproveLog log = new MkSaleExchangeApproveLog();
        log.setExchangeId(exchangeId);
        log.setActionType(actionType);
        log.setApproveOpinion(opinion);
        log.setApproveBy(operName);
        exchangeApproveLogMapper.insertApproveLog(log);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int approveExchange(Long exchangeId, boolean approved, String opinion)
    {
        String operName = SecurityUtils.getUsername();
        Map<String, Object> head = tradeMapper.selectSaleExchangeForSubmit(exchangeId);
        if (head == null)
        {
            throw new ServiceException("换货单不存在");
        }
        if (!"0".equals(String.valueOf(head.get("status"))))
        {
            throw new ServiceException("非待审批状态的换货单不能审批");
        }
        if ("1".equals(String.valueOf(head.get("isReversed"))))
        {
            throw new ServiceException("该单据已冲红，不能审批");
        }
        if (StringUtils.isNotEmpty(opinion) && opinion.length() > 500)
        {
            throw new ServiceException("审批意见不能超过500字");
        }
        String targetStatus = approved ? "1" : "2";
        int updated = tradeMapper.approveSaleExchange(exchangeId, targetStatus, opinion, operName);
        if (updated < 1)
        {
            throw new ServiceException("审批失败：换货单状态已变化，请刷新后重试");
        }
        // 写入审批记录（2通过 3驳回）
        insertExchangeApproveLog(exchangeId, approved ? "2" : "3", approved ? (StringUtils.isEmpty(opinion) ? "审批通过" : opinion) : (StringUtils.isEmpty(opinion) ? "审批驳回" : opinion), operName);

        // 审批通过仅更新状态；实际出入库改由列表「一键出入库」手动触发，避免自动扣库
        return 1;
    }

    /** 已通过换货单一键换货（列表操作）：换回入库 + 换发出库，重复点击拦截 */
    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> postExchange(Long exchangeId)
    {
        String operName = SecurityUtils.getUsername();
        Map<String, Object> head = tradeMapper.selectSaleExchangeHeader(exchangeId);
        if (head == null)
        {
            throw new ServiceException("换货单不存在");
        }
        if (!"1".equals(String.valueOf(head.get("status"))))
        {
            throw new ServiceException("只有审批通过的换货单才能一键换货");
        }
        if ("1".equals(String.valueOf(head.get("isReversed"))))
        {
            throw new ServiceException("已冲红的换货单不能出入库");
        }
        String exchangeNo = String.valueOf(head.get("exchangeNo"));
        if (tradeMapper.countStockLog(exchangeNo, "exchange_out") > 0)
        {
            throw new ServiceException("该换货单已执行一键换货，请勿重复操作");
        }
        if (head.get("outWarehouseId") == null || head.get("inWarehouseId") == null)
        {
            throw new ServiceException("换货单仓库信息缺失，无法过账");
        }
        Long outWarehouseId = Long.valueOf(String.valueOf(head.get("outWarehouseId")));
        Long inWarehouseId = Long.valueOf(String.valueOf(head.get("inWarehouseId")));
        List<SaleExchangeRequest.ExchangeItem> outItems = loadExchangeItems(exchangeId, "0");
        List<SaleExchangeRequest.ExchangeItem> inItems = loadExchangeItems(exchangeId, "1");
        BigDecimal outQty = BigDecimal.ZERO;
        BigDecimal outAmount = BigDecimal.ZERO;
        for (SaleExchangeRequest.ExchangeItem it : outItems)
        {
            outQty = outQty.add(new BigDecimal(it.getQuantity()));
            outAmount = outAmount.add((it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO)
                    .multiply(new BigDecimal(it.getQuantity())));
        }
        BigDecimal inQty = BigDecimal.ZERO;
        BigDecimal inAmount = BigDecimal.ZERO;
        for (SaleExchangeRequest.ExchangeItem it : inItems)
        {
            inQty = inQty.add(new BigDecimal(it.getQuantity()));
            inAmount = inAmount.add((it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO)
                    .multiply(new BigDecimal(it.getQuantity())));
        }
        // 同步生成 WMS 出入库单：换回商品退回入库，换发商品发给客户出库
        String inboundNo = numberRuleService.generateNumber("wms_inbound");
        tradeMapper.insertInboundOrder(inboundNo, "2", outWarehouseId, outQty, outAmount, operName,
                "销售换货换回入库，关联换货单：" + exchangeNo);
        Long inboundId = tradeMapper.selectInboundOrderIdByNo(inboundNo);
        for (SaleExchangeRequest.ExchangeItem it : outItems)
        {
            tradeMapper.insertInboundOrderDetail(inboundId, it.getMaterialId(), new BigDecimal(it.getQuantity()),
                    it.getUnitPrice(), operName);
        }
        String outboundNo = numberRuleService.generateNumber("wms_outbound");
        tradeMapper.insertExchangeOutboundOrder(outboundNo, inWarehouseId, inQty, operName,
                "销售换货换发出库，关联换货单：" + exchangeNo);
        Long outboundId = tradeMapper.selectExchangeOutboundOrderIdByNo(outboundNo);
        for (SaleExchangeRequest.ExchangeItem it : inItems)
        {
            tradeMapper.insertExchangeOutboundOrderDetail(outboundId, it.getMaterialId(), new BigDecimal(it.getQuantity()), operName);
        }
        // 换回入库（退回商品按「商品 + 仓库 + 空批次」聚合累加）
        for (SaleExchangeRequest.ExchangeItem it : outItems)
        {
            int stockUpdated = tradeMapper.addStock(it.getMaterialId(), outWarehouseId, "",
                    new BigDecimal(it.getQuantity()), operName);
            if (stockUpdated < 1)
            {
                tradeMapper.addStockInsert(it.getMaterialId(), outWarehouseId, "",
                        new BigDecimal(it.getQuantity()), operName);
            }
            tradeMapper.insertInventoryLog(it.getMaterialId(), outWarehouseId, "",
                    new BigDecimal(it.getQuantity()), exchangeNo, operName, "exchange_in", "销售换货换回入库");
        }
        // 换发出库（按批次扣减，负库存政策）
        for (SaleExchangeRequest.ExchangeItem it : inItems)
        {
            deductStockForExchange(exchangeNo, it, inWarehouseId, operName);
        }
        int posted = tradeMapper.markExchangePosted(exchangeId, operName);
        if (posted < 1)
        {
            throw new ServiceException("换货单状态已变化，过账失败，请刷新后重试");
        }
        // 换货差额并入原订单收款计划（正=应收，负=应退），不再单独生成结算行
        String settleTip = "";
        BigDecimal diff = head.get("diffAmount") != null
                ? new BigDecimal(String.valueOf(head.get("diffAmount"))) : inAmount.subtract(outAmount);
        Long orderId = head.get("orderId") != null ? Long.valueOf(String.valueOf(head.get("orderId"))) : null;
        if (orderId == null && head.get("orderNo") != null)
        {
            orderId = mkOrderMapper.selectOrderIdByNo(String.valueOf(head.get("orderNo")));
        }
        syncExchangeDiff(orderId);
        if (diff.compareTo(BigDecimal.ZERO) != 0)
        {
            settleTip = "，差额 " + diff.abs().toPlainString() + " 元已计入订单"
                    + (diff.compareTo(BigDecimal.ZERO) > 0 ? "应收" : "应退");
        }
        Map<String, Object> r = new HashMap<>();
        r.put("exchangeNo", exchangeNo);
        r.put("exchangeStatus", "3");
        r.put("message", "一键换货成功，换回已入库、换发已出库，单据已完成" + settleTip);
        return r;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int refundExchange(ExchangeRefundRequest request)
    {
        if (request == null || request.getExchangeId() == null)
        {
            throw new ServiceException("换货单不能为空");
        }
        Map<String, Object> head = tradeMapper.selectSaleExchangeHeader(request.getExchangeId());
        if (head == null)
        {
            throw new ServiceException("换货单不存在");
        }
        if (!"3".equals(String.valueOf(head.get("status"))))
        {
            throw new ServiceException("仅已完成的换货单可以退款");
        }
        if ("1".equals(String.valueOf(head.get("isReversed"))))
        {
            throw new ServiceException("已冲销的换货单不能退款");
        }
        if (head.get("diffAmount") == null)
        {
            throw new ServiceException("该换货单没有差额，无需退款");
        }
        BigDecimal diff = new BigDecimal(String.valueOf(head.get("diffAmount")));
        if (diff.compareTo(BigDecimal.ZERO) >= 0)
        {
            throw new ServiceException("该换货单不存在应退差额");
        }
        BigDecimal refunded = head.get("refundedAmount") != null
                ? new BigDecimal(String.valueOf(head.get("refundedAmount"))) : BigDecimal.ZERO;
        BigDecimal remaining = diff.abs().subtract(refunded);
        if (remaining.compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("该换货单已退款完成");
        }
        BigDecimal amount = request.getRefundAmount();
        if (amount == null || amount.compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("退款金额必须大于 0");
        }
        if (amount.compareTo(remaining) > 0)
        {
            throw new ServiceException("退款金额不能大于待退金额 " + remaining.toPlainString() + " 元");
        }
        String operName = SecurityUtils.getUsername();
        java.util.Date refundDate = StringUtils.isNotEmpty(request.getRefundDate())
                ? DateUtils.parseDate(request.getRefundDate()) : new java.util.Date();
        int rows = tradeMapper.addExchangeRefund(request.getExchangeId(), amount, refundDate, operName);
        if (rows < 1)
        {
            throw new ServiceException("换货单状态已变化，退款登记失败，请刷新后重试");
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int voidExchange(Long exchangeId, String voidReason)
    {
        if (voidReason == null || voidReason.trim().isEmpty())
        {
            throw new ServiceException("请填写作废原因");
        }
        String operName = SecurityUtils.getUsername();
        Map<String, Object> head = tradeMapper.selectSaleExchangeHeader(exchangeId);
        if (head == null)
        {
            throw new ServiceException("换货单不存在");
        }
        String status = String.valueOf(head.get("status"));
        if ("9".equals(status))
        {
            throw new ServiceException("该换货单已作废");
        }
        if ("1".equals(String.valueOf(head.get("isReversed"))))
        {
            throw new ServiceException("已冲红的换货单不能作废");
        }
        BigDecimal refunded = head.get("refundedAmount") != null
                ? new BigDecimal(String.valueOf(head.get("refundedAmount"))) : BigDecimal.ZERO;
        if (refunded.compareTo(BigDecimal.ZERO) > 0)
        {
            throw new ServiceException("该换货单已发生差额退款 " + refunded.toPlainString()
                    + " 元，不能作废；如需处理请先走财务退款冲销");
        }
        String exchangeNo = String.valueOf(head.get("exchangeNo"));
        // 已完成（已过账）的换货单：反向过账，换回入库扣回、换发出库回补
        if ("3".equals(status) || "1".equals(String.valueOf(head.get("stockDone"))))
        {
            if (head.get("outWarehouseId") == null || head.get("inWarehouseId") == null)
            {
                throw new ServiceException("换货单仓库信息缺失，无法作废");
            }
            Long outWarehouseId = Long.valueOf(String.valueOf(head.get("outWarehouseId")));
            Long inWarehouseId = Long.valueOf(String.valueOf(head.get("inWarehouseId")));
            for (SaleExchangeRequest.ExchangeItem it : loadExchangeItems(exchangeId, "0"))
            {
                deductStockForVoid(exchangeNo, it, outWarehouseId, operName);
            }
            for (SaleExchangeRequest.ExchangeItem it : loadExchangeItems(exchangeId, "1"))
            {
                int stockUpdated = tradeMapper.addStock(it.getMaterialId(), inWarehouseId, "",
                        new BigDecimal(it.getQuantity()), operName);
                if (stockUpdated < 1)
                {
                    tradeMapper.addStockInsert(it.getMaterialId(), inWarehouseId, "",
                            new BigDecimal(it.getQuantity()), operName);
                }
                tradeMapper.insertInventoryLog(it.getMaterialId(), inWarehouseId, "",
                        new BigDecimal(it.getQuantity()), exchangeNo, operName, "exchange_void_in", "换货作废：回补换发出库");
            }
        }
        int rows = tradeMapper.markExchangeVoid(exchangeId, operName, voidReason.trim());
        if (rows < 1)
        {
            throw new ServiceException("换货单状态已变化，作废失败，请刷新后重试");
        }
        insertExchangeApproveLog(exchangeId, "4", "作废：" + voidReason.trim(), operName);
        // 作废后重算订单换货差额（已作废状态不参与汇总）
        Long orderId = head.get("orderId") != null ? Long.valueOf(String.valueOf(head.get("orderId"))) : null;
        if (orderId == null && head.get("orderNo") != null)
        {
            orderId = mkOrderMapper.selectOrderIdByNo(String.valueOf(head.get("orderNo")));
        }
        syncExchangeDiff(orderId);
        return rows;
    }

    /** 作废回滚：扣回换回入库库存，与系统出入口一致采用负库存政策（先扣为负数，后续补货冲抵） */
    private void deductStockForVoid(String exchangeNo, SaleExchangeRequest.ExchangeItem it, Long warehouseId, String operName)
    {
        BigDecimal remain = new BigDecimal(it.getQuantity());
        List<Map<String, Object>> batches = tradeMapper.selectAvailableBatches(it.getMaterialId(), warehouseId);
        BigDecimal availableTotal = BigDecimal.ZERO;
        for (Map<String, Object> b : batches)
        {
            if (remain.compareTo(BigDecimal.ZERO) <= 0) { break; }
            BigDecimal available = new BigDecimal(String.valueOf(b.get("available")));
            availableTotal = availableTotal.add(available);
            if (available.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            BigDecimal take = available.min(remain);
            if (tradeMapper.deductBatchStock((Long) b.get("inventoryId"), take, operName) > 0)
            {
                String batchNo = b.get("batchNo") != null ? String.valueOf(b.get("batchNo")) : "";
                tradeMapper.insertInventoryLog(it.getMaterialId(), warehouseId, batchNo, take, exchangeNo, operName,
                        "exchange_void_out", "换货作废：扣回换回入库");
                remain = remain.subtract(take);
            }
        }
        if (remain.compareTo(BigDecimal.ZERO) > 0)
        {
            if (mkStockPolicy.isCheckStock())
            {
                throw new ServiceException("换回商品（物料ID " + it.getMaterialId() + "）库存不足（可用 "
                        + availableTotal.toPlainString() + "，需 " + it.getQuantity() + "），已开启库存严格校验（mk.stock.checkStock=true），无法作废该换货单");
            }
            // 负库存政策：不足部分扣入空批次行（可扣成负数），无该行则插入负数行
            int updated = tradeMapper.deductNegativeStock(it.getMaterialId(), warehouseId, remain, operName);
            if (updated < 1)
            {
                tradeMapper.insertNegativeStock(it.getMaterialId(), warehouseId, remain, operName);
            }
            tradeMapper.insertInventoryLog(it.getMaterialId(), warehouseId, "", remain, exchangeNo, operName,
                    "exchange_void_out", "换货作废：扣回换回入库（负库存欠货）");
        }
    }

    /**
     * 换货差额并入订单收款计划：按该订单已完成且未冲红的换货单重算；订单无计划时先补建
     */
    private void syncExchangeDiff(Long orderId)
    {
        if (orderId == null)
        {
            return;
        }
        if (mkPaymentPlanMapper.countPaymentPlanByOrderId(orderId) == 0)
        {
            MkPaymentPlan plan = new MkPaymentPlan();
            plan.setOrderId(orderId);
            plan.setPlanDate(new java.util.Date());
            plan.setCreateBy(SecurityUtils.getUsername());
            mkPaymentPlanService.insertPaymentPlan(plan);
        }
        mkPaymentPlanMapper.syncExchangeDiffByOrderId(orderId);
        mkPaymentPlanMapper.refreshPaymentStatusByOrderId(orderId);
    }

    /** 从落库明细行加载指定方向的明细（审批过账用，避免依赖前端传参） */
    private List<SaleExchangeRequest.ExchangeItem> loadExchangeItems(Long exchangeId, String direction)
    {
        List<SaleExchangeRequest.ExchangeItem> list = new java.util.ArrayList<>();
        for (Map<String, Object> row : tradeMapper.selectSaleExchangeItems(exchangeId))
        {
            if (!direction.equals(String.valueOf(row.get("direction"))))
            {
                continue;
            }
            SaleExchangeRequest.ExchangeItem it = new SaleExchangeRequest.ExchangeItem();
            it.setMaterialId(Long.valueOf(String.valueOf(row.get("materialId"))));
            Object qty = row.get("quantity");
            it.setQuantity(qty instanceof Number ? ((Number) qty).intValue() : Integer.parseInt(String.valueOf(qty)));
            Object price = row.get("unitPrice");
            it.setUnitPrice(price != null ? new BigDecimal(String.valueOf(price)) : BigDecimal.ZERO);
            list.add(it);
        }
        return list;
    }

    @Override
    public List<Map<String, Object>> selectExchangeList(String exchangeNo, String customerName, String orderNo, String status,
                                                        String approveBy, String beginTime, String endTime)
    {
        return tradeMapper.selectSaleExchangeList(exchangeNo, customerName, orderNo, status, approveBy, beginTime, endTime);
    }

    @Override
    public Map<String, Object> selectExchangeDetail(Long exchangeId)
    {
        Map<String, Object> head = tradeMapper.selectSaleExchangeHeader(exchangeId);
        if (head == null)
        {
            throw new ServiceException("换货单不存在");
        }
        head.put("outItems", tradeMapper.selectSaleExchangeItems(exchangeId).stream()
                .filter(i -> "0".equals(String.valueOf(i.get("direction")))).collect(java.util.stream.Collectors.toList()));
        head.put("inItems", tradeMapper.selectSaleExchangeItems(exchangeId).stream()
                .filter(i -> "1".equals(String.valueOf(i.get("direction")))).collect(java.util.stream.Collectors.toList()));
        head.put("approveLogList", exchangeApproveLogMapper.selectApproveLogByExchangeId(exchangeId));
        return head;
    }

    @Override
    public int deleteExchangeDraft(Long exchangeId)
    {
        Map<String, Object> head = tradeMapper.selectSaleExchangeForSubmit(exchangeId);
        String st = head == null ? null : String.valueOf(head.get("status"));
        if (!"4".equals(st) && !"2".equals(st))
        {
            throw new ServiceException("仅草稿或已驳回状态的换货单可删除");
        }
        return tradeMapper.deleteSaleExchangeDraft(exchangeId);
    }

    // ==================== 进货开单 ====================
    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> createPurchaseBilling(PurchaseBillingRequest request)
    {
        String operName = SecurityUtils.getUsername();
        if (request.getWarehouseId() == null)
        {
            throw new ServiceException("收货仓库不能为空");
        }
        if (request.getItems() == null || request.getItems().isEmpty())
        {
            throw new ServiceException("进货明细不能为空");
        }
        BigDecimal total = BigDecimal.ZERO;
        BigDecimal totalQty = BigDecimal.ZERO;
        for (PurchaseBillingRequest.PurchaseItem it : request.getItems())
        {
            if (it.getMaterialId() == null || it.getQuantity() == null || it.getQuantity() <= 0)
            {
                throw new ServiceException("进货明细的商品与数量必须有效");
            }
            Map<String, Object> m = tradeMapper.selectMaterialInfo(it.getMaterialId());
            if (m == null)
            {
                throw new ServiceException("商品不存在：ID=" + it.getMaterialId());
            }
            if (!"0".equals(String.valueOf(m.get("status"))))
            {
                throw new ServiceException("商品已停用，不能进货：" + m.get("materialName"));
            }
            total = total.add((it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO).multiply(new BigDecimal(it.getQuantity())));
            totalQty = totalQty.add(new BigDecimal(it.getQuantity()));
        }
        String billNo = numberRuleService.generateNumber("pms_purchase_billing");
        request.setBillNo(billNo);
        request.setTotalAmount(total);
        request.setCreateBy(operName);
        tradeMapper.insertPurchaseBilling(request);
        Long billId = tradeMapper.selectPurchaseBillIdByNo(billNo);

        // 同步生成 WMS 入库单（状态=已完成），保证进货在入库单中可追溯
        String inboundNo = numberRuleService.generateNumber("wms_inbound");
        tradeMapper.insertInboundOrder(inboundNo, "0", request.getWarehouseId(), totalQty, total, operName,
                "进货开单入库，关联进货单：" + billNo);
        Long inboundId = tradeMapper.selectInboundOrderIdByNo(inboundNo);

        for (PurchaseBillingRequest.PurchaseItem it : request.getItems())
        {
            BigDecimal amt = (it.getUnitPrice() != null ? it.getUnitPrice() : BigDecimal.ZERO).multiply(new BigDecimal(it.getQuantity()));
            tradeMapper.insertPurchaseBillingItem(billId, it.getMaterialId(), it.getQuantity(), it.getUnitPrice(), amt);
            tradeMapper.insertInboundOrderDetail(inboundId, it.getMaterialId(), new BigDecimal(it.getQuantity()),
                    it.getUnitPrice(), operName);
            int updated = tradeMapper.addStock(it.getMaterialId(), request.getWarehouseId(), "", new BigDecimal(it.getQuantity()), operName);
            if (updated < 1)
            {
                tradeMapper.addStockInsert(it.getMaterialId(), request.getWarehouseId(), "", new BigDecimal(it.getQuantity()), operName);
            }
            tradeMapper.insertInventoryLog(it.getMaterialId(), request.getWarehouseId(), "", new BigDecimal(it.getQuantity()), billNo, operName, "purchase_in", "进货开单入库");
            // 最新进价回写
            if (it.getUnitPrice() != null && it.getUnitPrice().compareTo(BigDecimal.ZERO) > 0)
            {
                tradeMapper.updateMaterialCostPrice(it.getMaterialId(), it.getUnitPrice(), operName);
            }
        }

        // 生成供应商应付（进货正数，挂供应商往来账）
        if (request.getSupplierId() != null)
        {
            supplierApMapper.insertAp(request.getSupplierId(), "purchase", billNo, total, "进货应付", operName);
        }

        Map<String, Object> r = new HashMap<>();
        r.put("billNo", billNo);
        r.put("totalAmount", total);
        r.put("message", "进货成功，货已入库，最新进价已更新");
        return r;
    }
}
