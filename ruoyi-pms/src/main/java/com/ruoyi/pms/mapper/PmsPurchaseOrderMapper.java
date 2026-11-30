package com.ruoyi.pms.mapper;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.pms.domain.PmsPurchaseOrder;
import com.ruoyi.pms.domain.PmsPurchaseOrderDetail;

/**
 * 采购订单 Mapper
 *
 * @author ruoyi
 */
public interface PmsPurchaseOrderMapper
{
    public List<PmsPurchaseOrder> selectPurchaseOrderList(PmsPurchaseOrder order);
    public PmsPurchaseOrder selectPurchaseOrderById(Long orderId);
    public int insertPurchaseOrder(PmsPurchaseOrder order);
    public int updatePurchaseOrder(PmsPurchaseOrder order);
    public int deletePurchaseOrderByIds(Long[] orderIds);
    public List<PmsPurchaseOrderDetail> selectOrderDetailByOrderId(Long orderId);
    public PmsPurchaseOrderDetail selectOrderDetailById(Long detailId);
    public int insertOrderDetail(PmsPurchaseOrderDetail detail);
    public int updateOrderDetail(PmsPurchaseOrderDetail detail);
    public int deleteOrderDetailByOrderId(Long orderId);

    // ==================== 采购订单冲红（红字反冲，参考销售开单） ====================

    /** 是否存在有效采购退货单（未作废） */
    public int countValidReturnByOrderId(Long orderId);

    /** 订单关联的入库单（经收货验收生成） */
    public List<Map<String, Object>> selectInboundOrdersByOrderId(Long orderId);

    /** 入库单明细（冲红镜像用） */
    public List<Map<String, Object>> selectInboundDetailsForRed(Long inboundOrderId);

    /** 生成红字入库单（负数镜像） */
    public int insertRedInboundHead(@Param("origOrderNo") String origOrderNo, @Param("remark") String remark,
                                    @Param("operName") String operName);

    /** 按单号查入库单ID */
    public Long selectInboundIdByNo(String orderNo);

    /** 生成红字入库单明细（负数镜像） */
    public int insertRedInboundDetails(@Param("redOrderId") Long redOrderId, @Param("origOrderId") Long origOrderId,
                                       @Param("operName") String operName);

    /** 原入库单标记已冲红 */
    public int markInboundReversed(String orderNo);

    /** 冲红作废关联收货单（软删 + 备注标注） */
    public int cancelReceivesByOrderId(@Param("orderId") Long orderId, @Param("reason") String reason,
                                       @Param("operName") String operName);

    /** 订单明细已收数量清零 */
    public int resetOrderDetailReceived(Long orderId);

    /** 库存回退（负数扣减，行不在则插入负数行） */
    public int reverseStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                            @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty,
                            @Param("operName") String operName);

    public int reverseStockInsert(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                                  @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty,
                                  @Param("operName") String operName);

    /** 冲红库存流水 */
    public int insertRedInventoryLog(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                                     @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty,
                                     @Param("refOrderNo") String refOrderNo, @Param("operName") String operName,
                                     @Param("remarkTxt") String remarkTxt);

    /** 采购应付已记账金额（ref_type=purchase） */
    public BigDecimal selectApAmountByRefNo(String orderNo);

    /** 删除订单对应的供应商应付往来账（含冲红记录） */
    public int deleteApByRefNo(String orderNo);

    /** 采购冲红应付冲减（负数记账） */
    public int insertApNegative(@Param("supplierId") Long supplierId, @Param("refType") String refType,
                                @Param("refNo") String refNo, @Param("amount") BigDecimal amount,
                                @Param("remark") String remark, @Param("operName") String operName);

    // ==================== 采购订单一键入库（参考销售开单出库） ====================

    /** 入库：存在同仓同批次行则加数量 */
    public int addStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                        @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty,
                        @Param("operName") String operName);

    /** 入库：直接插入新行（addStock 更新 0 行时调用） */
    public int addStockInsert(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                              @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty,
                              @Param("operName") String operName);

    /** 一键入库库存流水（change_type=purchase_in，变动前后数量按同仓同批次当前库存推算） */
    public int insertPurchaseInventoryLog(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                                          @Param("batchNo") String batchNo, @Param("changeType") String changeType,
                                          @Param("qty") BigDecimal qty, @Param("refOrderType") String refOrderType,
                                          @Param("refOrderNo") String refOrderNo, @Param("operName") String operName,
                                          @Param("remarkTxt") String remarkTxt);

    /** 一步式入库单（状态=已完成，货已入库） */
    public int insertFastInboundHead(@Param("orderNo") String orderNo, @Param("warehouseId") Long warehouseId,
                                     @Param("supplierId") Long supplierId,
                                     @Param("totalQty") BigDecimal totalQty, @Param("totalAmount") BigDecimal totalAmount,
                                     @Param("remark") String remark,
                                     @Param("operName") String operName);

    /** 一步式入库单明细（plan=received=putaway=qty，空批次） */
    public int insertFastInboundDetail(@Param("orderId") Long orderId, @Param("materialId") Long materialId,
                                       @Param("materialCode") String materialCode, @Param("materialName") String materialName,
                                       @Param("specModel") String specModel, @Param("unit") String unit,
                                       @Param("qty") BigDecimal qty, @Param("unitPrice") BigDecimal unitPrice,
                                       @Param("operName") String operName);
}
