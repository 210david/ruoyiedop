package com.ruoyi.mk.mapper;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.mk.domain.billing.SaleBillingRequest;

/**
 * 销售开单（一步式）跨模块 Mapper
 * 涉及 wms_material / wms_inventory / wms_outbound_order(_detail) / mk_order(_item)，零 Java 依赖。
 *
 * @author ruoyi
 */
public interface MkSaleBillingMapper
{
    /** 商品信息（含成本参考价） */
    Map<String, Object> selectMaterialInfo(@Param("materialId") Long materialId);

    /** 某仓库某商品的可用库存合计（qty - lock_qty，未含批次维度的汇总） */
    BigDecimal selectAvailableQty(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId);

    /** 查该仓库该商品按 FEFO 顺序的批次库存（qty - lock_qty > 0），用于扣减分摊 */
    List<Map<String, Object>> selectAvailableBatches(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId);

    /** 批量查询可用库存（qty - lock_qty）按物料+仓库汇总：开单出库弹窗可用库存列与多仓分配校验 */
    List<Map<String, Object>> selectAvailableStock(@Param("materialIds") List<Long> materialIds);

    /** 库存扣减（按批次） */
    int deductBatchStock(@Param("inventoryId") Long inventoryId, @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 负库存政策：空批次行无条件扣减（允许扣成负数，先出货后补货） */
    int deductNegativeStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                            @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 负库存政策：无空批次行时插入负数库存行 */
    int insertNegativeStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                            @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 插入出库单头（一步完成状态=3 已完成） */
    int insertOutboundDone(@Param("orderNo") String orderNo, @Param("warehouseId") Long warehouseId,
                           @Param("totalQty") BigDecimal totalQty, @Param("remark") String remark, @Param("operName") String operName);

    /** 查刚插入的出库单ID */
    Long selectOutboundIdByNo(@Param("orderNo") String orderNo);

    /** 插入出库单明细 */
    int insertOutboundDetail(@Param("orderId") Long orderId, @Param("materialId") Long materialId,
                             @Param("materialCode") String materialCode, @Param("materialName") String materialName,
                             @Param("specModel") String specModel, @Param("unit") String unit,
                             @Param("batchNo") String batchNo, @Param("planQty") BigDecimal planQty);

    /** 插入库存流水（出库） */
    int insertInventoryLog(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                           @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty,
                           @Param("refOrderNo") String refOrderNo, @Param("operName") String operName);

    /** 查刚生成的 mk_order 单号（用于回写日志关联） */
    String selectOrderNoById(@Param("orderId") Long orderId);

    /** 出库成功后自动创建销售发货单（带入出库单号），shipmentId 回写到 m.shipmentId */
    int insertAutoShipment(@Param("m") Map<String, Object> m);

    /** 自动创建销售发货单明细 */
    int insertAutoShipmentDetail(@Param("d") Map<String, Object> d);

    // ==================== 销售开单冲红（红字反冲） ====================

    /** 查订单关联的发货单（含出库单关联），用于冲红定位原出库单 */
    List<Map<String, Object>> selectShipmentsByOrderId(@Param("orderId") Long orderId);

    /** 查关联发货单中已生成应收单的数量（fin_ar_order source_type='shipment'） */
    int countArByShipmentIds(@Param("shipmentIds") List<Long> shipmentIds);

    /** 查出库单头（冲红校验与定位用） */
    Map<String, Object> selectOutboundHeadForRed(@Param("outboundId") Long outboundId);

    /** 查出库单明细（批次 + 实出数量，用于镜像负数与库存回补） */
    List<Map<String, Object>> selectOutboundDetailsForRed(@Param("outboundId") Long outboundId);

    /** 插入红字反冲出库单头（负数数量，red_flag='1'） */
    int insertRedOutboundHead(@Param("orderNo") String orderNo, @Param("warehouseId") Long warehouseId,
                              @Param("totalQty") BigDecimal totalQty, @Param("remark") String remark,
                              @Param("redRefNo") String redRefNo, @Param("operName") String operName);

    /** 插入红字反冲出库单明细（负数数量） */
    int insertRedOutboundDetail(@Param("orderId") Long orderId, @Param("materialId") Long materialId,
                                @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty);

    /** 库存回补：按批次加回（批次行不存在则返回 0，由服务层插入新行） */
    int restoreBatchStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                          @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 库存回补：批次行不存在时插入正数库存行 */
    int insertRestoreStockRow(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                              @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 插入库存流水（冲红回补，正向数量） */
    int insertRedInventoryLog(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                              @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty,
                              @Param("refOrderNo") String refOrderNo, @Param("operName") String operName);

    /** 原出库单标记已冲红（red_ref_no = 冲红单号） */
    int markOutboundReversed(@Param("outboundId") Long outboundId, @Param("redRefNo") String redRefNo, @Param("operName") String operName);

    /** 冲红后取消关联发货单（软删除 + 备注标注，避免财务应收扫描误扫已取消状态） */
    int cancelShipmentsByOrderId(@Param("orderId") Long orderId, @Param("redRefNo") String redRefNo, @Param("operName") String operName);

    /** 冲红后清零订单明细已出库数量 */
    int resetOrderItemsShippedQty(@Param("orderId") Long orderId);
}
