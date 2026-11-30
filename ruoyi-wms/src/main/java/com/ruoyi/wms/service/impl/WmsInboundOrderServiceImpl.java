package com.ruoyi.wms.service.impl;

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
import com.ruoyi.wms.domain.WmsInboundOrder;
import com.ruoyi.wms.domain.WmsInboundOrderDetail;
import com.ruoyi.wms.domain.WmsMaterial;
import com.ruoyi.food.domain.FoodBatch;
import com.ruoyi.food.service.IFoodBatchService;
import com.ruoyi.wms.domain.WmsWarehouse;
import com.ruoyi.wms.mapper.WmsInboundOrderMapper;
import com.ruoyi.wms.mapper.WmsMaterialMapper;
import com.ruoyi.wms.mapper.WmsWarehouseMapper;
import com.ruoyi.wms.service.IWmsInboundOrderService;
import com.ruoyi.wms.service.IWmsInventoryService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.system.utils.MessageHelper;

@Service
public class WmsInboundOrderServiceImpl implements IWmsInboundOrderService
{
    @Autowired
    private WmsInboundOrderMapper wmsInboundOrderMapper;

    @Autowired
    private IWmsInventoryService wmsInventoryService;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private MessageHelper messageHelper;

    @Autowired
    private WmsMaterialMapper wmsMaterialMapper;

    @Autowired
    private IFoodBatchService foodBatchService;

    @Autowired
    private WmsWarehouseMapper wmsWarehouseMapper;

    @Override
    @DataScope(deptAlias = "wms_inbound_order")
    public List<WmsInboundOrder> selectInboundOrderList(WmsInboundOrder order)
    {
        return wmsInboundOrderMapper.selectInboundOrderList(order);
    }

    @Override
    public WmsInboundOrder selectInboundOrderById(Long orderId)
    {
        WmsInboundOrder order = wmsInboundOrderMapper.selectInboundOrderById(orderId);
        if (order != null)
        {
            order.setDetailList(wmsInboundOrderMapper.selectInboundDetailByOrderId(orderId));
        }
        return order;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertInboundOrder(WmsInboundOrder order)
    {
        if (StringUtils.isEmpty(order.getOrderNo()))
        {
            Map<String, String> params = new HashMap<>();
        if (StringUtils.isNotEmpty(order.getOrderType())) { params.put("inboundType", order.getOrderType()); }
        order.setOrderNo(mkNumberRuleService.generateNumber("wms_inbound", params));
        }
        order.setDelFlag("0");
        if (order.getStatus() == null)
        {
            order.setStatus("0");
        }
        // calculate total（数量与金额一次算清，见 calcOrderTotals）
        BigDecimal[] totals = calcOrderTotals(order.getDetailList());
        order.setTotalQty(totals[0]);
        order.setTotalAmount(totals[1]);
        int rows = wmsInboundOrderMapper.insertInboundOrder(order);
        // insert details
        if (order.getDetailList() != null)
        {
            for (WmsInboundOrderDetail d : order.getDetailList())
            {
                d.setOrderId(order.getOrderId());
                d.setReceivedQty(BigDecimal.ZERO);
                d.setPutawayQty(BigDecimal.ZERO);
                d.setDelFlag("0");
                wmsInboundOrderMapper.insertInboundDetail(d);
            }
        }
        return rows;
    }

    /**
     * 一步式新增：保存后直接提交，跳过「草稿→手动提交」环节。
     * 仅用于前端手工新增入口；PMS 采购收货自动生成的入库单仍走 insertInboundOrder 保留草稿，
     * 由后续验收/上架流程驱动，避免影响既有关联单据。
     */
    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertAndSubmitInboundOrder(WmsInboundOrder order)
    {
        int rows = insertInboundOrder(order);
        if (rows > 0 && order.getOrderId() != null)
        {
            submitInboundOrder(order.getOrderId());
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateInboundOrder(WmsInboundOrder order)
    {
        // delete old details and re-insert
        wmsInboundOrderMapper.deleteInboundDetailByOrderId(order.getOrderId());
        if (order.getDetailList() != null)
        {
            for (WmsInboundOrderDetail d : order.getDetailList())
            {
                d.setOrderId(order.getOrderId());
                d.setDelFlag("0");
                wmsInboundOrderMapper.insertInboundDetail(d);
            }
        }
        BigDecimal[] totals = calcOrderTotals(order.getDetailList());
        order.setTotalQty(totals[0]);
        order.setTotalAmount(totals[1]);
        return wmsInboundOrderMapper.updateInboundOrder(order);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteInboundOrderByIds(Long[] orderIds)
    {
        int rows = wmsInboundOrderMapper.deleteInboundOrderByIds(orderIds);
        // 入库单删除后同步关闭关联消息提醒，避免消息中心残留"孤儿消息"
        for (Long orderId : orderIds)
        {
            messageHelper.markHandled("wms", orderId);
        }
        return rows;
    }

    /**
     * 计算入库单头汇总：返回 [计划总数量, 计划总金额]
     *
     * <p>【为什么要有这个方法】wms_inbound_order.total_amount 原先只有字段和 Mapper 映射，
     * 全工程无任何写入点，导致「入库按类型统计」的金额恒为 0。
     * 这里统一在新增/修改入库单时按明细计算：数量取 plan_qty，
     * 金额取 plan_qty × unit_price（含税，与入库单价口径一致），保留 2 位小数。</p>
     *
     * <p>单据完成时（status=3）会由 {@link #calcReceivedAmount} 按实收数量覆盖。
     * 明细为空时返回 [0, 0]，不返回 null，避免下游报表出现 NULL 拼接。</p>
     */
    private BigDecimal[] calcOrderTotals(List<WmsInboundOrderDetail> details)
    {
        BigDecimal totalQty = BigDecimal.ZERO;
        BigDecimal totalAmount = BigDecimal.ZERO;
        if (details != null)
        {
            for (WmsInboundOrderDetail d : details)
            {
                BigDecimal qty = d.getPlanQty() == null ? BigDecimal.ZERO : d.getPlanQty();
                totalQty = totalQty.add(qty);
                if (d.getUnitPrice() != null)
                {
                    totalAmount = totalAmount.add(qty.multiply(d.getUnitPrice()));
                }
            }
        }
        return new BigDecimal[] {
                totalQty,
                totalAmount.setScale(2, java.math.RoundingMode.HALF_UP)
        };
    }

    /**
     * 计算「真实入库金额」：按明细实收数量 × 含税单价汇总，保留 2 位小数。
     *
     * <p>用于入库单完成（status=3）时回写 total_amount，与「入库按类型统计」
     * 报表口径对齐（该报表统计已完成单据）。</p>
     *
     * <p>明细可能因跨库位上架被拆分成多行，同批次数量分散到多行，
     * 但每行有自己的 received_qty 与 unit_price，逐行相乘再汇总不会重复计数。</p>
     */
    private BigDecimal calcReceivedAmount(List<WmsInboundOrderDetail> details)
    {
        BigDecimal amount = BigDecimal.ZERO;
        if (details != null)
        {
            for (WmsInboundOrderDetail d : details)
            {
                BigDecimal qty = d.getReceivedQty() == null ? BigDecimal.ZERO : d.getReceivedQty();
                if (d.getUnitPrice() != null)
                {
                    amount = amount.add(qty.multiply(d.getUnitPrice()));
                }
            }
        }
        return amount.setScale(2, java.math.RoundingMode.HALF_UP);
    }

    @Override
    public String generateOrderNo()
    {
        return mkNumberRuleService.generateNumber("wms_inbound");
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int doReceive(Long orderId, Long detailId, BigDecimal receivedQty,
                         Date productionDate, Date expiryDate, String extBatchNo)
    {
        WmsInboundOrder order = wmsInboundOrderMapper.selectInboundOrderById(orderId);
        if (order == null || !"1".equals(order.getStatus()))
        {
            throw new ServiceException("入库单状态不正确，无法收货");
        }
        // 仓库级模式：收货即入库，不再单独走上架步骤
        boolean locationMode = isLocationMode(order.getWarehouseId());
        List<WmsInboundOrderDetail> details = wmsInboundOrderMapper.selectInboundDetailByOrderId(orderId);
        WmsInboundOrderDetail target = null;
        for (WmsInboundOrderDetail d : details)
        {
            if (d.getDetailId().equals(detailId))
            {
                target = d;
                break;
            }
        }
        if (target == null)
        {
            throw new ServiceException("入库明细不存在");
        }
        if (receivedQty == null || receivedQty.compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("收货数量必须大于0");
        }
        // 校验累计收货数量不能超过计划数量（防止超收破坏账实一致性）
        BigDecimal planQty = target.getPlanQty() == null ? BigDecimal.ZERO : target.getPlanQty();
        BigDecimal alreadyReceived = target.getReceivedQty() == null ? BigDecimal.ZERO : target.getReceivedQty();
        if (alreadyReceived.add(receivedQty).compareTo(planQty) > 0)
        {
            throw new ServiceException("累计收货数量不能超过计划数量，计划：" + planQty.stripTrailingZeros().toPlainString()
                    + "，已收：" + alreadyReceived.stripTrailingZeros().toPlainString()
                    + "，本次：" + receivedQty.stripTrailingZeros().toPlainString());
        }
        // 效期管理物料：收货确认批次必填且自动生成（采购手填批次映射为供应商外部批次），批次进待检
        // 收货弹框填写的效期信息优先于单据明细默认值
        if (productionDate != null)
        {
            target.setProductionDate(productionDate);
        }
        if (expiryDate != null)
        {
            target.setExpiryDate(expiryDate);
        }
        if (StringUtils.isNotEmpty(extBatchNo) && StringUtils.isEmpty(target.getBatchNo()))
        {
            target.setBatchNo(extBatchNo);
        }
        ensureInboundBatch(order, target);
        target.setReceivedQty(alreadyReceived.add(receivedQty));
        wmsInboundOrderMapper.updateInboundDetail(target);

        // check if all received
        boolean allReceived = true;
        for (WmsInboundOrderDetail d : details)
        {
            if (d.getReceivedQty().compareTo(d.getPlanQty()) < 0)
            {
                allReceived = false;
                break;
            }
        }
        if (allReceived)
        {
            order.setStatus("2");
            wmsInboundOrderMapper.updateInboundOrder(order);
        }
        // 仓库级模式一步式：本次收货数量直接入库（默认库位 0），全部收货后单据自动完成
        if (!locationMode)
        {
            doPutaway(orderId, detailId, null, receivedQty);
        }
        return 1;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertAndReceiveInboundOrder(WmsInboundOrder order)
    {
        if (isLocationMode(order.getWarehouseId()))
        {
            throw new ServiceException("该仓库已启用库位管理，请先保存入库单再逐行收货上架");
        }
        int rows = insertAndSubmitInboundOrder(order);
        if (rows > 0 && order.getOrderId() != null)
        {
            batchReceive(order.getOrderId());
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int batchReceive(Long orderId)
    {
        WmsInboundOrder order = wmsInboundOrderMapper.selectInboundOrderById(orderId);
        if (order == null || !"1".equals(order.getStatus()))
        {
            throw new ServiceException("入库单状态不正确，无法一键入库");
        }
        if (isLocationMode(order.getWarehouseId()))
        {
            throw new ServiceException("该仓库已启用库位管理，请逐行收货并按库位上架");
        }
        List<WmsInboundOrderDetail> details = wmsInboundOrderMapper.selectInboundDetailByOrderId(orderId);
        if (details == null || details.isEmpty())
        {
            throw new ServiceException("入库单明细不能为空");
        }
        int pendingCount = 0;
        java.util.List<String> missingDateMaterials = new java.util.ArrayList<>();
        for (WmsInboundOrderDetail d : details)
        {
            BigDecimal plan = d.getPlanQty() == null ? BigDecimal.ZERO : d.getPlanQty();
            BigDecimal received = d.getReceivedQty() == null ? BigDecimal.ZERO : d.getReceivedQty();
            if (received.compareTo(plan) >= 0)
            {
                continue;
            }
            pendingCount++;
            WmsMaterial material = wmsMaterialMapper.selectMaterialById(d.getMaterialId());
            boolean expiryManage = material != null && "1".equals(material.getIsExpiryManage());
            if (expiryManage && d.getProductionDate() == null && d.getExpiryDate() == null)
            {
                String desc = StringUtils.isNotEmpty(d.getMaterialName()) ? d.getMaterialName()
                        : (StringUtils.isNotEmpty(d.getMaterialCode()) ? d.getMaterialCode() : String.valueOf(d.getMaterialId()));
                missingDateMaterials.add(desc);
            }
        }
        if (pendingCount == 0)
        {
            throw new ServiceException("没有待收货的明细");
        }
        if (!missingDateMaterials.isEmpty())
        {
            throw new ServiceException("以下效期物料需填写生产日期或到期日期后才能一键入库："
                    + String.join("、", missingDateMaterials) + "，请单独收货");
        }
        int count = 0;
        for (WmsInboundOrderDetail d : details)
        {
            BigDecimal plan = d.getPlanQty() == null ? BigDecimal.ZERO : d.getPlanQty();
            BigDecimal received = d.getReceivedQty() == null ? BigDecimal.ZERO : d.getReceivedQty();
            BigDecimal remain = plan.subtract(received);
            if (remain.compareTo(BigDecimal.ZERO) <= 0)
            {
                continue;
            }
            // 收货 + 自动入库（仓库级一步式）
            doReceive(orderId, d.getDetailId(), remain, null, null, null);
            count++;
        }
        return count;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int submitInboundOrder(Long orderId)
    {
        WmsInboundOrder order = wmsInboundOrderMapper.selectInboundOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("入库单不存在");
        }
        if (!"0".equals(order.getStatus()))
        {
            throw new ServiceException("只有草稿状态的入库单才能提交");
        }
        // 校验明细不能为空
        List<WmsInboundOrderDetail> details = wmsInboundOrderMapper.selectInboundDetailByOrderId(orderId);
        if (details == null || details.isEmpty())
        {
            throw new ServiceException("入库单明细不能为空，无法提交");
        }
        order.setStatus("1");
        int rows = wmsInboundOrderMapper.updateInboundOrder(order);
        // 发送消息：入库单已提交，请安排收货
        String inboundTypeText = getInboundTypeText(order.getOrderType());
        messageHelper.sendMessage(
            "入库单" + order.getOrderNo() + "已提交，请安排收货",
            "入库类型：" + inboundTypeText + "，仓库：" + (order.getWarehouseName() != null ? order.getWarehouseName() : "") + "，总数量：" + order.getTotalQty(),
            "4", "2", "wms", orderId,
            "/wms/inbound/detail?id=" + orderId,
            "wms:inbound:edit",
            "1",  // bizStatus: 待收货
            "入库作业"  // bizEntryName
        );
        return rows;
    }

    /** 仓库是否启用库位管理 */
    private boolean isLocationMode(Long warehouseId)
    {
        WmsWarehouse warehouse = wmsWarehouseMapper.selectWarehouseById(warehouseId);
        return warehouse != null && warehouse.getEnableLocation() != null
                && warehouse.getEnableLocation() == 1;
    }

    /**
     * 解析上架库位：
     * 仓库未启用库位管理（enable_location=0）→ 统一落到虚拟默认库位 0，忽略前端传值；
     * 仓库启用库位管理 → 必须传库位，且库位必须是该仓库下的仓位节点。
     */
    private Long resolvePutawayLocation(Long warehouseId, Long locationId)
    {
        WmsWarehouse warehouse = wmsWarehouseMapper.selectWarehouseById(warehouseId);
        boolean locationMode = warehouse != null && warehouse.getEnableLocation() != null
                && warehouse.getEnableLocation() == 1;
        if (!locationMode)
        {
            return 0L;
        }
        if (wmsWarehouseMapper.countLocationsByWarehouseId(warehouseId) == 0)
        {
            throw new ServiceException("仓库【" + warehouse.getWarehouseName() + "】已启用库位管理但尚未配置仓位，请先在仓库管理中新增仓位");
        }
        if (locationId == null)
        {
            throw new ServiceException("该仓库已启用库位管理，请选择上架库位");
        }
        WmsWarehouse location = wmsWarehouseMapper.selectWarehouseById(locationId);
        if (location == null || !"3".equals(location.getNodeType()))
        {
            throw new ServiceException("上架库位不存在或不是仓位节点");
        }
        String ancestors = location.getAncestors();
        boolean belongs = false;
        if (StringUtils.isNotEmpty(ancestors))
        {
            for (String id : ancestors.split(","))
            {
                if (warehouseId.toString().equals(id.trim()))
                {
                    belongs = true;
                    break;
                }
            }
        }
        if (!belongs)
        {
            throw new ServiceException("上架库位不属于当前仓库");
        }
        return locationId;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int doPutaway(Long orderId, Long detailId, Long locationId, BigDecimal putawayQty)
    {
        WmsInboundOrder order = wmsInboundOrderMapper.selectInboundOrderById(orderId);
        boolean locationMode = order != null && isLocationMode(order.getWarehouseId());
        // 仓库级模式允许在待收货阶段由「收货即入库」自动调用
        boolean statusOk = order != null && (locationMode
                ? "2".equals(order.getStatus())
                : ("1".equals(order.getStatus()) || "2".equals(order.getStatus())));
        if (!statusOk)
        {
            throw new ServiceException("入库单状态不正确，无法上架");
        }
        // 按仓库库位管理模式解析实际入库库位：仅仓库级统一落到虚拟默认库位 0
        locationId = resolvePutawayLocation(order.getWarehouseId(), locationId);
        List<WmsInboundOrderDetail> details = wmsInboundOrderMapper.selectInboundDetailByOrderId(orderId);
        WmsInboundOrderDetail target = null;
        for (WmsInboundOrderDetail d : details)
        {
            if (d.getDetailId().equals(detailId))
            {
                target = d;
                break;
            }
        }
        if (target == null)
        {
            throw new ServiceException("入库明细不存在");
        }
        if (putawayQty == null || putawayQty.compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("上架数量必须大于0");
        }
        // 校验：本行「已上架 + 本次上架」不得超过本行已收数量。
        // 【原实现缺陷】原先用同物料同批次的汇总已上架量(totalPutaway)与本行 receivedQty 比较，
        // 当同一物料分多行（如不同计划批次）时，会把其他行的上架量算进本行额度，
        // 导致合法的上架请求被误拒。上架是对明细行的动作，额度必须按行计算；
        // 跨行汇总只在「整单是否上架完成」时使用。
        BigDecimal thisLinePutaway = target.getPutawayQty() == null
                ? BigDecimal.ZERO : target.getPutawayQty();
        BigDecimal thisLineReceived = target.getReceivedQty() == null
                ? BigDecimal.ZERO : target.getReceivedQty();
        if (thisLinePutaway.add(putawayQty).compareTo(thisLineReceived) > 0)
        {
            throw new ServiceException("上架数量不能超过该行已收数量，本行已收："
                    + thisLineReceived.stripTrailingZeros().toPlainString()
                    + "，已上架：" + thisLinePutaway.stripTrailingZeros().toPlainString()
                    + "，本次：" + putawayQty.stripTrailingZeros().toPlainString());
        }
        String username = SecurityUtils.getUsername();

        // 判断是否需要拆分：已有不同库位时，查找或创建拆分行
        if (target.getLocationId() != null && !target.getLocationId().equals(locationId))
        {
            // 先查找是否已有同物料+同库位的拆分行
            WmsInboundOrderDetail existingSplit = null;
            for (WmsInboundOrderDetail d : details)
            {
                if (!d.getDetailId().equals(target.getDetailId())
                        && d.getMaterialId().equals(target.getMaterialId())
                        && (d.getBatchNo() == null ? target.getBatchNo() == null : d.getBatchNo().equals(target.getBatchNo()))
                        && locationId.equals(d.getLocationId()))
                {
                    existingSplit = d;
                    break;
                }
            }
            if (existingSplit != null)
            {
                existingSplit.setPutawayQty(existingSplit.getPutawayQty().add(putawayQty));
                wmsInboundOrderMapper.updateInboundDetail(existingSplit);
            }
            else
            {
                WmsInboundOrderDetail splitDetail = new WmsInboundOrderDetail();
                splitDetail.setOrderId(orderId);
                splitDetail.setMaterialId(target.getMaterialId());
                splitDetail.setPlanQty(BigDecimal.ZERO);
                splitDetail.setReceivedQty(BigDecimal.ZERO);
                splitDetail.setPutawayQty(putawayQty);
                splitDetail.setBatchNo(target.getBatchNo());
                splitDetail.setProductionDate(target.getProductionDate());
                splitDetail.setExpiryDate(target.getExpiryDate());
                splitDetail.setLocationId(locationId);
                splitDetail.setUnitPrice(target.getUnitPrice());
                splitDetail.setCreateBy(username);
                wmsInboundOrderMapper.insertInboundDetail(splitDetail);
            }
        }
        else
        {
            target.setPutawayQty(target.getPutawayQty().add(putawayQty));
            target.setLocationId(locationId);
            wmsInboundOrderMapper.updateInboundDetail(target);
        }

        // add inventory
        wmsInventoryService.addInventory(target.getMaterialId(), order.getWarehouseId(), locationId,
                target.getBatchNo(), putawayQty, "0", "inbound", order.getOrderNo(),
                username, target.getProductionDate(), target.getExpiryDate());

        // check if all putaway: 按物料+批次分组汇总
        boolean allPutaway = true;
        // 重新查询明细列表（可能新增了拆分行）
        details = wmsInboundOrderMapper.selectInboundDetailByOrderId(orderId);
        // 按 materialId + batchNo 分组，检查每组 putawayQty 合计 >= receivedQty
        java.util.Map<String, BigDecimal> groupPutaway = new java.util.HashMap<>();
        java.util.Map<String, BigDecimal> groupReceived = new java.util.HashMap<>();
        for (WmsInboundOrderDetail d : details)
        {
            String key = d.getMaterialId() + "_" + (d.getBatchNo() == null ? "" : d.getBatchNo());
            groupPutaway.merge(key, d.getPutawayQty() == null ? BigDecimal.ZERO : d.getPutawayQty(), BigDecimal::add);
            groupReceived.merge(key, d.getReceivedQty() == null ? BigDecimal.ZERO : d.getReceivedQty(), BigDecimal::add);
        }
        for (java.util.Map.Entry<String, BigDecimal> entry : groupReceived.entrySet())
        {
            BigDecimal received = entry.getValue();
            BigDecimal putaway = groupPutaway.getOrDefault(entry.getKey(), BigDecimal.ZERO);
            if (received.compareTo(BigDecimal.ZERO) > 0 && putaway.compareTo(received) < 0)
            {
                allPutaway = false;
                break;
            }
        }
        // 仓库级「收货即入库」可能发生在部分收货阶段，必须同时满足「全部收货」才允许完成单据
        boolean allReceived = true;
        for (WmsInboundOrderDetail d : details)
        {
            BigDecimal plan = d.getPlanQty() == null ? BigDecimal.ZERO : d.getPlanQty();
            BigDecimal received = d.getReceivedQty() == null ? BigDecimal.ZERO : d.getReceivedQty();
            if (received.compareTo(plan) < 0)
            {
                allReceived = false;
                break;
            }
        }
        if (allPutaway && allReceived)
        {
            order.setStatus("3");
            order.setCompleteDate(new Date());
            // 【金额口径】完成时按「实收数量 × 单价」重算总金额。
            // 创建/修改时算的是计划金额（plan_qty × unit_price），
            // 而「已完成入库统计」看的是真实入库金额，收多少才算多少钱。
            order.setTotalAmount(calcReceivedAmount(details));
            wmsInboundOrderMapper.updateInboundOrder(order);
            // 发送消息：入库单已完成（仓库级为一步式入库，库位级为上架完成）
            messageHelper.sendMessage(
                "入库单" + order.getOrderNo() + (locationMode ? "上架完成" : "入库完成"),
                (locationMode ? "入库单已完成全部上架" : "入库单已完成全部入库")
                        + "，仓库：" + (order.getWarehouseName() != null ? order.getWarehouseName() : ""),
                "1", "1", "wms", orderId,
                "/wms/inbound/order?id=" + orderId,
                "wms:inbound:edit",
                null,
                "入库单管理"  // bizEntryName
            );
            // 入库完成，标记之前的消息为已处理
            messageHelper.markHandled("wms", orderId);
            // 更新关联的收货单状态为已入库
            try
            {
                wmsInboundOrderMapper.updateReceiveStatusByInboundOrderId(orderId);
            }
            catch (Exception e)
            {
                // 忽略错误，不影响入库单主流程
                System.err.println("更新收货单状态失败：" + e.getMessage());
            }
        }
        return 1;
    }

    /**
     * 效期管理物料收货批次处理：
     * 采购入库(0)/生产入库(1)/退货入库(2) → 自动生成内部批次（规则引擎），手填批次映射为外部批次号，状态待检；
     * 调拨入库(3) → 沿用原批次号；多次部分收货复用首次生成的批次
     */
    private void ensureInboundBatch(WmsInboundOrder order, WmsInboundOrderDetail target)
    {
        WmsMaterial material = wmsMaterialMapper.selectMaterialById(target.getMaterialId());
        boolean expiryManage = material != null && "1".equals(material.getIsExpiryManage());
        if (!expiryManage)
        {
            return;
        }
        if (target.getProductionDate() == null && target.getExpiryDate() == null)
        {
            throw new ServiceException("物料【" + (target.getMaterialName() != null ? target.getMaterialName() : "") + "】启用效期管理，收货必须填写生产日期或到期日期");
        }
        if ("3".equals(order.getOrderType()))
        {
            if (StringUtils.isEmpty(target.getBatchNo()))
            {
                throw new ServiceException("调拨入库必须携带原批次号");
            }
            return;
        }
        if (target.getBatchId() != null)
        {
            return;
        }
        String manualBatchNo = target.getBatchNo();
        FoodBatch batch = new FoodBatch();
        batch.setMaterialId(target.getMaterialId());
        batch.setMaterialCode(target.getMaterialCode());
        batch.setMaterialName(target.getMaterialName());
        batch.setSourceType("0".equals(order.getOrderType()) ? "1" : ("1".equals(order.getOrderType()) ? "2" : "5"));
        batch.setSourceBillType("inbound");
        batch.setSourceBillId(order.getOrderId());
        batch.setProduceDate(target.getProductionDate());
        batch.setReceiveDate(new Date());
        batch.setShelfLifeDays(material.getShelfLifeDays());
        batch.setExpireDate(target.getExpiryDate());
        batch.setQtyUnit(target.getUnit());
        batch.setExtBatchCode(StringUtils.isEmpty(manualBatchNo) ? null : manualBatchNo);
        batch.setBatchStatus("0");
        batch.setCreateBy(SecurityUtils.getUsername());
        foodBatchService.insertBatch(batch);
        target.setBatchId(batch.getBatchId());
        target.setBatchNo(batch.getBatchCode());
        target.setExtBatchNo(StringUtils.isEmpty(manualBatchNo) ? null : manualBatchNo);
    }

    /**
     * 入库类型字典转换
     */
    private String getInboundTypeText(String orderType)
    {
        if (orderType == null) return "-";
        switch (orderType)
        {
            case "0": return "采购入库";
            case "1": return "生产入库";
            case "2": return "退货入库";
            case "3": return "调拨入库";
            default: return orderType;
        }
    }
}
