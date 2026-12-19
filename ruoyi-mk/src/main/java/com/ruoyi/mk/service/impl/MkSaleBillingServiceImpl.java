package com.ruoyi.mk.service.impl;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.MkOrder;
import com.ruoyi.mk.domain.MkOrderItem;
import com.ruoyi.mk.domain.billing.SaleBillingRequest;
import com.ruoyi.mk.mapper.MkOrderMapper;
import com.ruoyi.mk.mapper.MkSaleBillingMapper;
import com.ruoyi.mk.service.IMkCustomerPriceService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mk.service.IMkSaleBillingService;

/**
 * 销售开单（一步式）Service 实现
 * 流程：校验库存 → 生成订单（已审核2）→ 生成出库单（已完成3，直接扣库存）→ 改价回写默认价（方案B）。
 * 已保存单据存价格快照（订单明细单价即快照），回写只影响以后的新单。
 *
 * @author ruoyi
 */
@Service
public class MkSaleBillingServiceImpl implements IMkSaleBillingService
{
    @Autowired
    private MkSaleBillingMapper billingMapper;

    @Autowired
    private MkOrderMapper mkOrderMapper;

    @Autowired
    private com.ruoyi.mk.mapper.MkOrderReturnMapper mkOrderReturnMapper;

    @Autowired
    private com.ruoyi.mk.mapper.MkTradeBillingMapper tradeBillingMapper;

    @Autowired
    private com.ruoyi.mk.mapper.MkDealerSellFlowMapper dealerSellFlowMapper;

    @Autowired
    private IMkCustomerPriceService customerPriceService;

    @Autowired
    private IMkNumberRuleService numberRuleService;

    @Autowired
    private com.ruoyi.system.utils.MessageHelper messageHelper;

    @Autowired
    private com.ruoyi.mk.config.StockPolicy stockPolicy;

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> createBilling(SaleBillingRequest request)
    {
        String operName = SecurityUtils.getUsername();
        if (request.getCustomerId() == null || request.getWarehouseId() == null)
        {
            throw new ServiceException("客户与发货仓库不能为空");
        }
        if (request.getItems() == null || request.getItems().isEmpty())
        {
            throw new ServiceException("开单明细不能为空");
        }

        // 1. 明细校验：商品存在、数量>0（负库存政策：允许库存不足，先出货后补货）
        BigDecimal totalAmount = BigDecimal.ZERO;
        BigDecimal totalQty = BigDecimal.ZERO;
        List<MkOrderItem> orderItems = new ArrayList<>();
        for (SaleBillingRequest.BillingItem item : request.getItems())
        {
            if (item.getMaterialId() == null || item.getQuantity() == null || item.getQuantity().compareTo(BigDecimal.ZERO) <= 0)
            {
                throw new ServiceException("开单明细的商品与数量必须有效");
            }
            Map<String, Object> material = billingMapper.selectMaterialInfo(item.getMaterialId());
            if (material == null)
            {
                throw new ServiceException("商品不存在或已删除：ID=" + item.getMaterialId());
            }
            if (!"0".equals(String.valueOf(material.get("status"))))
            {
                throw new ServiceException("商品已停用，不能开单：" + material.get("materialName"));
            }
            BigDecimal price = item.getUnitPrice() != null ? item.getUnitPrice() : BigDecimal.ZERO;
            BigDecimal subtotal = price.multiply(item.getQuantity());
            MkOrderItem oi = new MkOrderItem();
            oi.setMaterialId(item.getMaterialId());
            oi.setMaterialCode(String.valueOf(material.get("materialCode")));
            oi.setProductName(String.valueOf(material.get("materialName")));
            oi.setProductSpec(material.get("specModel") != null ? String.valueOf(material.get("specModel")) : null);
            oi.setUnit(material.get("unit") != null ? String.valueOf(material.get("unit")) : null);
            oi.setQuantity(item.getQuantity());
            oi.setUnitPrice(price);
            oi.setSubtotal(subtotal);
            oi.setShippedQty(item.getQuantity());
            oi.setDeliverQty(item.getQuantity());
            oi.setRemark(item.getRemark());
            orderItems.add(oi);
            totalAmount = totalAmount.add(subtotal);
            totalQty = totalQty.add(item.getQuantity());
        }

        // 2. 生成销售订单（快速通道直接"已审核"状态，状态2）
        MkOrder order = new MkOrder();
        order.setCustomerId(request.getCustomerId());
        order.setSettleType(StringUtils.isEmpty(request.getSettleType()) ? "0" : request.getSettleType());
        order.setOrderStatus("2");
        order.setOrderAmount(totalAmount);
        order.setRemark(request.getRemark());
        order.setCreateBy(operName);
        order.setAuditBy(operName);
        order.setAuditTime(new java.util.Date());
        order.setAuditOpinion("销售开单快速通道自动审核");
        order.setItemList(orderItems);
        mkOrderMapper.insertOrder(order);
        for (MkOrderItem oi : orderItems)
        {
            oi.setOrderId(order.getOrderId());
            mkOrderMapper.insertOrderItem(oi);
        }
        String orderNo = billingMapper.selectOrderNoById(order.getOrderId());

        // 3. 生成出库单（状态3已完成，按批次扣减库存，FEFO顺序）
        String outboundNo = numberRuleService.generateNumber("wms_outbound");
        billingMapper.insertOutboundDone(outboundNo, request.getWarehouseId(), totalQty,
                "销售开单快速出库，关联订单：" + orderNo, operName);
        Long outboundId = billingMapper.selectOutboundIdByNo(outboundNo);
        for (MkOrderItem oi : orderItems)
        {
            deductStockByFefo(outboundId, outboundNo, oi, request.getWarehouseId(), operName);
        }

        // 4. 方案B：改价回写默认价（锁定的商品不回写，历史单不受影响）
        int writtenCount = 0;
        for (MkOrderItem oi : orderItems)
        {
            if (oi.getUnitPrice() != null && oi.getUnitPrice().compareTo(BigDecimal.ZERO) > 0)
            {
                boolean ok = customerPriceService.writebackPrice(request.getCustomerId(), oi.getMaterialId(), oi.getUnitPrice(), orderNo, operName);
                if (ok) { writtenCount++; }
            }
        }

        Map<String, Object> result = new HashMap<>();
        result.put("orderId", order.getOrderId());
        result.put("orderNo", orderNo);
        result.put("outboundNo", outboundNo);
        result.put("totalAmount", totalAmount);
        result.put("writtenPriceCount", writtenCount);
        result.put("message", "开单成功，货已从成品库出库");
        return result;
    }

    /** 按批次扣减（FEFO 顺序扣正库存；负库存政策：不足部分无条件扣成负数，先出货后补货） */
    private void deductStockByFefo(Long outboundId, String outboundNo, MkOrderItem oi, Long warehouseId, String operName)
    {
        BigDecimal remain = oi.getQuantity();
        // 先扣有货批次（空批次行优先，再按批次顺序）
        List<Map<String, Object>> batches = billingMapper.selectAvailableBatches(oi.getMaterialId(), warehouseId);
        BigDecimal availableTotal = BigDecimal.ZERO;
        for (Map<String, Object> b : batches)
        {
            if (remain.compareTo(BigDecimal.ZERO) <= 0) { break; }
            BigDecimal available = new BigDecimal(String.valueOf(b.get("available")));
            availableTotal = availableTotal.add(available);
            if (available.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            BigDecimal take = available.min(remain);
            int updated = billingMapper.deductBatchStock((Long) b.get("inventoryId"), take, operName);
            if (updated > 0)
            {
                String batchNo = b.get("batchNo") != null ? String.valueOf(b.get("batchNo")) : "";
                billingMapper.insertOutboundDetail(outboundId, oi.getMaterialId(), oi.getMaterialCode(),
                        oi.getProductName(), oi.getProductSpec(), oi.getUnit(), batchNo, take);
                billingMapper.insertInventoryLog(oi.getMaterialId(), warehouseId, batchNo, take, outboundNo, operName);
                remain = remain.subtract(take);
            }
        }
        // 剩余部分走负库存：扣入空批次行（可扣成负数），无该行则插入负数行；关闭负库存时直接拦截
        if (remain.compareTo(BigDecimal.ZERO) > 0)
        {
            if (!stockPolicy.isAllowNegative(warehouseId))
            {
                throw new ServiceException("物料【" + (StringUtils.isNotEmpty(oi.getProductName()) ? oi.getProductName() : String.valueOf(oi.getMaterialId()))
                        + "】可用库存不足（可用 " + availableTotal.toPlainString()
                        + "，需 " + oi.getQuantity().toPlainString() + "），当前仓库不允许负库存（wms.stock.allowNegative=0）");
            }
            int updated = billingMapper.deductNegativeStock(oi.getMaterialId(), warehouseId, remain, operName);
            if (updated < 1)
            {
                billingMapper.insertNegativeStock(oi.getMaterialId(), warehouseId, remain, operName);
            }
            billingMapper.insertOutboundDetail(outboundId, oi.getMaterialId(), oi.getMaterialCode(),
                    oi.getProductName(), oi.getProductSpec(), oi.getUnit(), "", remain);
            billingMapper.insertInventoryLog(oi.getMaterialId(), warehouseId, "", remain, outboundNo, operName);
            remain = BigDecimal.ZERO;
        }
    }

    @Override
    @Transactional(readOnly = true)
    public Map<Long, Map<Long, BigDecimal>> getOutboundStock(Long orderId)
    {
        List<MkOrderItem> items = mkOrderMapper.selectOrderItems(orderId);
        Map<Long, Map<Long, BigDecimal>> stockMap = new HashMap<>();
        if (items == null || items.isEmpty()) { return stockMap; }
        List<Long> materialIds = items.stream()
                .map(MkOrderItem::getMaterialId)
                .filter(java.util.Objects::nonNull)
                .distinct()
                .toList();
        if (materialIds.isEmpty()) { return stockMap; }
        for (Map<String, Object> row : billingMapper.selectAvailableStock(materialIds))
        {
            Long materialId = Long.valueOf(String.valueOf(row.get("materialId")));
            Long warehouseId = Long.valueOf(String.valueOf(row.get("warehouseId")));
            BigDecimal available = row.get("available") == null ? BigDecimal.ZERO : new BigDecimal(String.valueOf(row.get("available")));
            stockMap.computeIfAbsent(materialId, k -> new HashMap<>()).put(warehouseId, available);
        }
        // 无库存记录的物料补空映射，前端取值时得到 0 而非报错
        for (Long materialId : materialIds)
        {
            stockMap.computeIfAbsent(materialId, k -> new HashMap<>());
        }
        return stockMap;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> outboundOrder(Long orderId, Long warehouseId, List<Map<String, Object>> reqItems)    {
        String operName = SecurityUtils.getUsername();
        MkOrder order = mkOrderMapper.selectOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("订单不存在");
        }
        if (!"2".equals(order.getOrderStatus()) && !"3".equals(order.getOrderStatus()))
        {
            throw new ServiceException("只有已审核或部分出库发货的订单才能开单出库");
        }
        // warehouseId 可为空：新前端按明细逐行携带仓库（默认一楼成品库），旧接口仍走主仓库

        // 本次出库数量 itemId -> quantity；为空表示按剩余数量全量出库（兼容旧调用）
        // 同时收集明细级发货仓库（开单出库弹窗逐行选择，默认一楼成品库）：
        //   reqWhSeqMap：itemId -> 有序仓库列表（多选，按选择顺序优先扣第一个仓库，不够再依次补）
        //   reqWhMap：itemId -> 单仓库（兼容旧前端）
        // 以及明细级备注 itemId -> remark（弹窗内可编辑，保存后回写订单明细备注）
        Map<Long, BigDecimal> reqMap = new HashMap<>();
        Map<Long, Long> reqWhMap = new HashMap<>();
        Map<Long, List<Long>> reqWhSeqMap = new HashMap<>();
        Map<Long, String> reqRemarkMap = new HashMap<>();
        if (reqItems != null)
        {
            for (Map<String, Object> it : reqItems)
            {
                if (it == null || it.get("itemId") == null || it.get("quantity") == null) { continue; }
                Long itemId = Long.valueOf(String.valueOf(it.get("itemId")));
                BigDecimal qty = new BigDecimal(String.valueOf(it.get("quantity")));
                if (qty.compareTo(BigDecimal.ZERO) > 0) { reqMap.put(itemId, qty); }
                Object itWhs = it.get("warehouseIds");
                if (itWhs instanceof List)
                {
                    List<Long> whSeq = new ArrayList<>();
                    for (Object o : (List<?>) itWhs)
                    {
                        if (o != null && !String.valueOf(o).isEmpty()) { whSeq.add(Long.valueOf(String.valueOf(o))); }
                    }
                    if (!whSeq.isEmpty()) { reqWhSeqMap.put(itemId, whSeq); }
                }
                Object itWh = it.get("warehouseId");
                if (itWh != null && !String.valueOf(itWh).isEmpty())
                {
                    reqWhMap.put(itemId, Long.valueOf(String.valueOf(itWh)));
                }
                Object itRemark = it.get("remark");
                if (itRemark != null)
                {
                    reqRemarkMap.put(itemId, String.valueOf(itRemark));
                }
            }
        }
        boolean partialMode = !reqMap.isEmpty();

        List<MkOrderItem> allItems = mkOrderMapper.selectOrderItems(orderId);
        if (allItems == null || allItems.isEmpty())
        {
            throw new ServiceException("订单明细为空，无法出库");
        }
        BigDecimal totalQty = BigDecimal.ZERO;
        BigDecimal totalAmount = BigDecimal.ZERO;
        List<MkOrderItem> pending = new ArrayList<>();
        // 多仓分配片段：itemId -> [(warehouseId, qty)]，按用户选择的仓库顺序，优先第一个仓库出完
        Map<Long, List<Object[]>> allocMap = new LinkedHashMap<>();
        for (MkOrderItem src : allItems)
        {
            BigDecimal ordered = src.getQuantity() == null ? BigDecimal.ZERO : src.getQuantity();
            BigDecimal shipped = src.getShippedQty() == null ? BigDecimal.ZERO : src.getShippedQty();
            BigDecimal left = ordered.subtract(shipped);
            if (left.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            BigDecimal thisQty = partialMode ? reqMap.get(src.getItemId()) : left;
            if (thisQty == null || thisQty.compareTo(BigDecimal.ZERO) <= 0) { continue; }
            if (thisQty.compareTo(left) > 0)
            {
                throw new ServiceException("出库数量不能超过订单剩余未出库数量：" + (src.getProductName() != null ? src.getProductName() : String.valueOf(src.getItemId())));
            }
            // 发货仓库序列：多选优先（按选择顺序），缺省回退单仓库（旧前端），再回退主仓库（旧调用）
            List<Long> whSeq = reqWhSeqMap.containsKey(src.getItemId())
                    ? reqWhSeqMap.get(src.getItemId())
                    : (reqWhMap.containsKey(src.getItemId())
                        ? new ArrayList<>(java.util.Collections.singletonList(reqWhMap.get(src.getItemId())))
                        : (warehouseId == null ? new ArrayList<>() : new ArrayList<>(java.util.Collections.singletonList(warehouseId))));
            if (whSeq.isEmpty())
            {
                throw new ServiceException("请为出库明细选择发货仓库：" + (src.getProductName() != null ? src.getProductName() : String.valueOf(src.getItemId())));
            }
            // 查询各候选仓库的可用库存（qty - lock_qty），多仓时按顺序优先第一个仓库出完，不够再依次补
            Map<Long, BigDecimal> whAvail = new HashMap<>();
            for (Long wid : whSeq)
            {
                BigDecimal av = billingMapper.selectAvailableQty(src.getMaterialId(), wid);
                whAvail.put(wid, av == null ? BigDecimal.ZERO : av);
            }
            // 多仓分配：数量从前往后切分，优先第一个仓库出完，不够再依次补；
            // 受可用库存约束的仓库按库存封顶；单仓模式不预扣限制，沿用扣减时按负库存策略校验的原逻辑
            List<Object[]> allocs = new ArrayList<>();
            BigDecimal remainQty = thisQty;
            boolean multiWh = whSeq.size() > 1;
            for (int i = 0; i < whSeq.size() && remainQty.compareTo(BigDecimal.ZERO) > 0; i++)
            {
                Long wid = whSeq.get(i);
                boolean negativeAllowed = stockPolicy.isAllowNegative(wid);
                BigDecimal take = remainQty;
                if (multiWh && !negativeAllowed)
                {
                    BigDecimal cap = whAvail.get(wid);
                    if (cap.compareTo(BigDecimal.ZERO) <= 0) { continue; }
                    if (take.compareTo(cap) > 0) { take = cap; }
                }
                allocs.add(new Object[]{wid, take});
                remainQty = remainQty.subtract(take);
            }
            if (remainQty.compareTo(BigDecimal.ZERO) > 0)
            {
                BigDecimal totalAvail = BigDecimal.ZERO;
                for (Long wid : whSeq) { totalAvail = totalAvail.add(whAvail.get(wid)); }
                throw new ServiceException("商品【" + (src.getProductName() != null ? src.getProductName() : String.valueOf(src.getItemId()))
                        + "】所选仓库可用库存合计不足（可用 " + totalAvail.toPlainString() + "，需 " + thisQty.toPlainString()
                        + "），且均不允许负库存；请补货或选择其他仓库");
            }
            allocMap.put(src.getItemId(), allocs);
            for (Object[] a : allocs)
            {
                Long wid = (Long) a[0];
                BigDecimal take = (BigDecimal) a[1];
                MkOrderItem oi = new MkOrderItem();
                oi.setItemId(src.getItemId());
                oi.setMaterialId(src.getMaterialId());
                oi.setMaterialCode(src.getMaterialCode());
                oi.setProductName(src.getProductName());
                oi.setProductSpec(src.getProductSpec());
                oi.setUnit(src.getUnit());
                oi.setQuantity(take);
                oi.setUnitPrice(src.getUnitPrice());
                oi.setSubtotal(src.getUnitPrice() == null ? BigDecimal.ZERO : src.getUnitPrice().multiply(take));
                oi.setShippedQty(shipped.add(thisQty));
                oi.setWarehouseId(wid);
                // 备注：出库弹窗编辑过则用编辑值，否则沿用订单明细备注
                oi.setRemark(reqRemarkMap.containsKey(src.getItemId()) ? reqRemarkMap.get(src.getItemId()) : src.getRemark());
                pending.add(oi);
                totalQty = totalQty.add(take);
                totalAmount = totalAmount.add(oi.getSubtotal());
            }
        }
        if (pending.isEmpty())
        {
            throw new ServiceException(partialMode ? "请填写有效的本次出库数量" : "该订单明细已全部发货，请勿重复出库");
        }
        if (partialMode && allocMap.size() < reqMap.size())
        {
            throw new ServiceException("存在无效的出库明细，请核对本次出库数量");
        }

        // 按仓库分组出库：同一订单可能存在商品在不同仓库，每个仓库生成独立的出库单与发货单
        Map<Long, List<MkOrderItem>> whGroups = new LinkedHashMap<>();
        for (MkOrderItem oi : pending)
        {
            whGroups.computeIfAbsent(oi.getWarehouseId(), k -> new ArrayList<>()).add(oi);
        }

        List<String> outboundNos = new ArrayList<>();
        List<String> shipmentNos = new ArrayList<>();
        for (Map.Entry<Long, List<MkOrderItem>> entry : whGroups.entrySet())
        {
            Long groupWhId = entry.getKey();
            List<MkOrderItem> groupItems = entry.getValue();
            BigDecimal groupQty = BigDecimal.ZERO;
            BigDecimal groupAmount = BigDecimal.ZERO;
            for (MkOrderItem oi : groupItems)
            {
                groupQty = groupQty.add(oi.getQuantity());
                groupAmount = groupAmount.add(oi.getSubtotal());
            }

            String outboundNo = numberRuleService.generateNumber("wms_outbound");
            billingMapper.insertOutboundDone(outboundNo, groupWhId, groupQty,
                    "销售开单出库，关联订单：" + order.getOrderNo(), operName);
            Long outboundId = billingMapper.selectOutboundIdByNo(outboundNo);
            for (MkOrderItem oi : groupItems)
            {
                deductStockByFefo(outboundId, outboundNo, oi, groupWhId, operName);
            }
            outboundNos.add(outboundNo);

            // 每个仓库组自动在发货管理建档，带入对应出库单号
            String shipmentNo = createAutoShipment(order, groupWhId, outboundId, outboundNo,
                    groupQty, groupAmount, groupItems, operName);
            shipmentNos.add(shipmentNo);
        }

        // 明细回写：按行去重（多仓分配时同一明细会拆成多个片段，只回写一次最终档案仓库与备注）
        Set<Long> writtenItemIds = new HashSet<>();
        for (MkOrderItem oi : pending)
        {
            if (!writtenItemIds.add(oi.getItemId())) { continue; }
            // 档案仓库：优先用户选择的第一个仓库（多仓时为首仓），否则保持原值
            List<Long> whSeq = reqWhSeqMap.containsKey(oi.getItemId())
                    ? reqWhSeqMap.get(oi.getItemId())
                    : (reqWhMap.containsKey(oi.getItemId())
                        ? new ArrayList<>(java.util.Collections.singletonList(reqWhMap.get(oi.getItemId())))
                        : null);
            Long archiveWh = (whSeq != null && !whSeq.isEmpty()) ? whSeq.get(0) : oi.getWarehouseId();
            MkOrderItem upd = new MkOrderItem();
            upd.setItemId(oi.getItemId());
            // 已出库数量：取该明细所有片段中最大的 shippedQty（各片段值相同，均为含本次出库后的总量）
            upd.setShippedQty(oi.getShippedQty());
            // 回写明细发货仓库档案（下次出库默认带出）与备注（出库弹窗可编辑）
            upd.setWarehouseId(archiveWh);
            upd.setRemark(oi.getRemark());
            mkOrderMapper.updateItemShippedQty(upd);
        }

        // 按全部明细的剩余数量决定状态：有剩余=部分出库发货(3)，无剩余=已出库发货(4)
        Map<Long, BigDecimal> shippedMap = new HashMap<>();
        for (MkOrderItem oi : pending) { shippedMap.put(oi.getItemId(), oi.getShippedQty()); }
        BigDecimal remainTotal = BigDecimal.ZERO;
        for (MkOrderItem src : allItems)
        {
            BigDecimal ordered = src.getQuantity() == null ? BigDecimal.ZERO : src.getQuantity();
            BigDecimal shipped = shippedMap.containsKey(src.getItemId()) ? shippedMap.get(src.getItemId())
                    : (src.getShippedQty() == null ? BigDecimal.ZERO : src.getShippedQty());
            BigDecimal left = ordered.subtract(shipped);
            if (left.compareTo(BigDecimal.ZERO) > 0) { remainTotal = remainTotal.add(left); }
        }
        String newStatus = remainTotal.compareTo(BigDecimal.ZERO) > 0 ? "3" : "4";
        MkOrder orderUpdate = new MkOrder();
        orderUpdate.setOrderId(orderId);
        orderUpdate.setOrderStatus(newStatus);
        if ("4".equals(newStatus))
        {
            // 全部出库完成：补写完成时间（退货驳回恢复状态依赖明细实况，但保持时间语义一致）
            orderUpdate.setFinishTime(new java.util.Date());
        }
        mkOrderMapper.updateOrder(orderUpdate);

        Map<String, Object> result = new HashMap<>();
        result.put("outboundNos", outboundNos);
        result.put("shipmentNos", shipmentNos);
        // 兼容旧字段：单仓库时即唯一单号；多仓库时取第一个
        result.put("outboundNo", outboundNos.isEmpty() ? "" : String.join("、", outboundNos));
        result.put("shipmentNo", shipmentNos.isEmpty() ? "" : String.join("、", shipmentNos));
        result.put("orderNo", order.getOrderNo());
        result.put("orderStatus", newStatus);
        result.put("totalQty", totalQty);
        result.put("totalAmount", totalAmount);
        result.put("message", whGroups.size() > 1
                ? "开单出库成功，已按明细仓库分 " + whGroups.size() + " 个仓库扣减库存"
                : "开单出库成功，已按所选仓库扣减库存");
        return result;
    }

    /** 出库成功后自动创建销售发货单：状态=已发货，带入出库单号与本次出库明细 */
    private String createAutoShipment(MkOrder order, Long warehouseId, Long outboundId, String outboundNo,
                                      BigDecimal totalQty, BigDecimal totalAmount,
                                      List<MkOrderItem> pending, String operName)
    {
        String shipmentNo = numberRuleService.generateNumber("shipment");
        Map<String, Object> head = new HashMap<>();
        head.put("shipmentNo", shipmentNo);
        head.put("orderId", order.getOrderId());
        head.put("orderNo", order.getOrderNo());
        head.put("customerId", order.getCustomerId());
        head.put("customerName", order.getCustomerName());
        head.put("warehouseId", warehouseId);
        head.put("totalQty", totalQty);
        head.put("totalAmount", totalAmount);
        head.put("outboundId", outboundId);
        head.put("outboundNo", outboundNo);
        head.put("operName", operName);
        head.put("remark", "由销售开单出库自动生成，出库单号：" + outboundNo);
        billingMapper.insertAutoShipment(head);
        Object sid = head.get("shipmentId");
        if (sid == null) { return shipmentNo; }
        Long shipmentId = Long.valueOf(String.valueOf(sid));
        for (MkOrderItem oi : pending)
        {
            Map<String, Object> d = new HashMap<>();
            d.put("shipmentId", shipmentId);
            d.put("orderItemId", oi.getItemId());
            d.put("productName", oi.getProductName());
            d.put("productSpec", oi.getProductSpec());
            d.put("unit", oi.getUnit());
            d.put("shipQty", oi.getQuantity());
            d.put("unitPrice", oi.getUnitPrice());
            d.put("amount", oi.getSubtotal());
            d.put("operName", operName);
            // 发货单明细备注：取订单明细备注（出库弹窗可编辑后的值），无备注时保留自动带出提示
            d.put("remark", oi.getRemark() != null && !oi.getRemark().isEmpty() ? oi.getRemark() : "销售开单出库自动带出");
            billingMapper.insertAutoShipmentDetail(d);
        }
        return shipmentNo;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> redReverseOrder(Long orderId, String redReason)
    {
        String operName = SecurityUtils.getUsername();
        if (StringUtils.isEmpty(redReason))
        {
            throw new ServiceException("冲红原因不能为空");
        }
        MkOrder order = mkOrderMapper.selectOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("订单不存在");
        }
        if (!"3".equals(order.getOrderStatus()) && !"4".equals(order.getOrderStatus()))
        {
            throw new ServiceException("只有部分出库发货或已出库发货的订单才能冲红");
        }
        // 已存在退货单时禁止冲红，避免退货入库与冲红重复回补库存、重复冲减应收
        if (mkOrderReturnMapper.countUnfinishedReturnByOrderId(orderId) > 0)
        {
            throw new ServiceException("该订单存在未完成的退货单，请先完成退货入库后才能冲红");
        }
        if (mkOrderReturnMapper.countFinishedReturnByOrderId(orderId) > 0)
        {
            throw new ServiceException("该订单已完成退货（退款），退货与冲红不能同时进行，不能冲红；如需售后请通过退货单处理");
        }
        // 已存在有效换货单时禁止冲红：冲红按原出库全量镜像，无法净额抵消换货的换回入库与换发出库
        List<String> activeExchangeNos = tradeBillingMapper.selectActiveExchangeNosByOrderId(orderId);
        if (activeExchangeNos != null && !activeExchangeNos.isEmpty())
        {
            throw new ServiceException("该订单已有换货单（" + String.join("、", activeExchangeNos)
                    + "），换货与冲红不能同时进行，不能冲红；如需冲红请先处理换货单");
        }

        // 1. 定位关联出库单（经发货单关联），校验应收与重复冲红
        List<Map<String, Object>> shipments = billingMapper.selectShipmentsByOrderId(orderId);
        if (shipments == null || shipments.isEmpty())
        {
            throw new ServiceException("该订单没有出库记录，无需冲红");
        }
        List<Long> shipmentIds = new ArrayList<>();
        List<Long> outboundIds = new ArrayList<>();
        for (Map<String, Object> s : shipments)
        {
            shipmentIds.add(Long.valueOf(String.valueOf(s.get("shipmentId"))));
            outboundIds.add(Long.valueOf(String.valueOf(s.get("outboundOrderId"))));
        }
        if (billingMapper.countArByShipmentIds(shipmentIds) > 0)
        {
            throw new ServiceException("该订单的出库已生成财务应收单，请先在财务模块冲销应收后再冲红");
        }

        // 2. 逐张原出库单生成镜像负数冲红单 + 库存按批次回补
        List<String> redNos = new ArrayList<>();
        for (Long outboundId : outboundIds)
        {
            Map<String, Object> head = billingMapper.selectOutboundHeadForRed(outboundId);
            if (head == null || !"0".equals(String.valueOf(head.get("delFlag"))))
            {
                continue;
            }
            if (head.get("redRefNo") != null && StringUtils.isNotEmpty(String.valueOf(head.get("redRefNo"))))
            {
                throw new ServiceException("出库单 " + head.get("orderNo") + " 已冲红，不可重复冲红");
            }
            String warehouseIdStr = String.valueOf(head.get("warehouseId"));
            Long warehouseId = Long.valueOf(warehouseIdStr);
            List<Map<String, Object>> details = billingMapper.selectOutboundDetailsForRed(outboundId);
            if (details == null || details.isEmpty())
            {
                continue;
            }
            BigDecimal totalQty = BigDecimal.ZERO;
            for (Map<String, Object> d : details)
            {
                totalQty = totalQty.add(new BigDecimal(String.valueOf(d.get("qty"))));
            }

            // 2.1 冲红单（负数镜像，摘要标注【红字反冲】+ 原单号）
            String redNo = numberRuleService.generateNumber("wms_outbound_red");
            billingMapper.insertRedOutboundHead(redNo, warehouseId, totalQty,
                    "【红字反冲】原出库单：" + head.get("orderNo") + "；冲红原因：" + redReason, String.valueOf(head.get("orderNo")), operName);
            Long redOutboundId = billingMapper.selectOutboundIdByNo(redNo);
            for (Map<String, Object> d : details)
            {
                Long materialId = Long.valueOf(String.valueOf(d.get("materialId")));
                String batchNo = d.get("batchNo") != null ? String.valueOf(d.get("batchNo")) : "";
                BigDecimal qty = new BigDecimal(String.valueOf(d.get("qty")));
                billingMapper.insertRedOutboundDetail(redOutboundId, materialId, batchNo, qty);

                // 2.2 库存按批次回补（原批次行不在则插入正数行）
                int restored = billingMapper.restoreBatchStock(materialId, warehouseId, batchNo, qty, operName);
                if (restored < 1)
                {
                    billingMapper.insertRestoreStockRow(materialId, warehouseId, batchNo, qty, operName);
                }
                billingMapper.insertRedInventoryLog(materialId, warehouseId, batchNo, qty, redNo, operName);
            }

            // 2.3 原出库单标记已冲红（防重复冲红）
            billingMapper.markOutboundReversed(outboundId, redNo, operName);
            redNos.add(redNo);
        }
        if (redNos.isEmpty())
        {
            throw new ServiceException("没有可冲红的出库单");
        }

        // 3. 取消关联发货单（软删 + 备注标注冲红单号）
        billingMapper.cancelShipmentsByOrderId(orderId, String.join("、", redNos), operName);

        // 3.1 冲红联动：作废基于这些发货单登记的经销商流向（出库已抵消，流向随之作废；重新出库后可再登记）
        int flowRemoved = dealerSellFlowMapper.deleteByShipmentIds(shipmentIds);

        // 4. 订单明细已出库数量清零，状态回到已审核（可重新开单出库更正）
        billingMapper.resetOrderItemsShippedQty(orderId);
        MkOrder orderUpdate = new MkOrder();
        orderUpdate.setOrderId(orderId);
        orderUpdate.setOrderStatus("2");
        orderUpdate.setUpdateBy(operName);
        mkOrderMapper.updateOrder(orderUpdate);

        // 5. 消息通知
        messageHelper.sendMessage(
            "销售开单" + order.getOrderNo() + "已冲红",
            "冲红单：" + String.join("、", redNos) + "，冲红原因：" + redReason
                + (flowRemoved > 0 ? "，已同步作废经销商流向登记 " + flowRemoved + " 条" : "")
                + "，库存已回补，订单回到已审核状态可重新开单",
            "1",   // 系统通知
            "2",   // 重要
            "mk",
            orderId,
            "/mk/order-execution/order?orderNo=" + order.getOrderNo(),
            "marketing:order:list",
            null,
            "销售订单"
        );

        Map<String, Object> result = new HashMap<>();
        result.put("redOutboundNos", String.join("、", redNos));
        result.put("orderNo", order.getOrderNo());
        result.put("orderStatus", "2");
        result.put("message", "冲红成功，库存已回补，订单回到已审核状态");
        return result;
    }
}
