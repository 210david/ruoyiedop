package com.ruoyi.mk.mapper;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.mk.domain.billing.SaleExchangeRequest;
import com.ruoyi.mk.domain.billing.PurchaseBillingRequest;

/**
 * 退货/换货/进货（一步式）跨模块 Mapper，零 Java 依赖。
 *
 * @author ruoyi
 */
public interface MkTradeBillingMapper
{
    // ===== 通用库存 =====
    BigDecimal selectAvailableQty(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId);

    int deductBatchStock(@Param("inventoryId") Long inventoryId, @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 负库存政策：空批次行无条件扣减（允许扣成负数，先出货后补货） */
    int deductNegativeStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                            @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 负库存政策：无空批次行时插入负数库存行 */
    int insertNegativeStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                            @Param("qty") BigDecimal qty, @Param("operName") String operName);

    List<Map<String, Object>> selectAvailableBatches(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId);

    /** 入库（有批次则入该批次，无则空批次行；qty 增加） */
    int addStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                 @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 入库（直接插入新行，供 addStock 更新 0 行时调用） */
    int addStockInsert(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                       @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty, @Param("operName") String operName);

    Map<String, Object> selectMaterialInfo(@Param("materialId") Long materialId);

    int insertInventoryLog(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                           @Param("batchNo") String batchNo, @Param("qty") BigDecimal qty,
                           @Param("refOrderNo") String refOrderNo, @Param("operName") String operName,
                           @Param("changeType") String changeType, @Param("remarkTxt") String remarkTxt);

    /** 回写商品最新进价 */
    int updateMaterialCostPrice(@Param("materialId") Long materialId, @Param("costPrice") BigDecimal costPrice, @Param("operName") String operName);

    /** 退货单入库明细：关联订单明细取商品ID与名称，含明细ID与已入库数量 */
    List<Map<String, Object>> selectReturnStockInItems(@Param("returnId") Long returnId);

    /** 累加退货明细已入库数量 */
    int updateReturnItemStockInQty(@Param("itemId") Long itemId, @Param("qty") BigDecimal qty);

    /** 更新退货单状态（5部分退货入库 / 6已退货入库） */
    int updateReturnStatus(@Param("returnId") Long returnId, @Param("status") String status);

    /** 出入库日志重复校验 */
    int countStockLog(@Param("refOrderNo") String refOrderNo, @Param("changeType") String changeType);

    /** 订单某商品的可换数量（已发货 - 已退货 - 已换回） */
    java.math.BigDecimal selectOrderReturnableQty(@Param("orderNo") String orderNo, @Param("materialId") Long materialId);

    // ===== 一步式退货入库单（同步生成 WMS 入库单） =====
    int insertInboundOrder(@Param("orderNo") String orderNo, @Param("orderType") String orderType,
                           @Param("warehouseId") Long warehouseId, @Param("totalQty") BigDecimal totalQty,
                           @Param("totalAmount") BigDecimal totalAmount, @Param("operName") String operName,
                           @Param("remark") String remark);
    Long selectInboundOrderIdByNo(@Param("orderNo") String orderNo);
    int insertInboundOrderDetail(@Param("orderId") Long orderId, @Param("materialId") Long materialId,
                                 @Param("qty") BigDecimal qty, @Param("unitPrice") BigDecimal unitPrice,
                                 @Param("operName") String operName);

    // ===== 销售换货出入库单（同步生成 WMS 出/入库单） =====
    int insertExchangeOutboundOrder(@Param("orderNo") String orderNo, @Param("warehouseId") Long warehouseId,
                                    @Param("totalQty") BigDecimal totalQty, @Param("operName") String operName,
                                    @Param("remark") String remark);
    Long selectExchangeOutboundOrderIdByNo(@Param("orderNo") String orderNo);
    int insertExchangeOutboundOrderDetail(@Param("orderId") Long orderId, @Param("materialId") Long materialId,
                                          @Param("qty") BigDecimal qty, @Param("operName") String operName);

    // ===== 销售换货 =====
    int insertSaleExchange(SaleExchangeRequest req);
    Long selectSaleExchangeIdByNo(@Param("exchangeNo") String exchangeNo);
    int insertSaleExchangeItem(@Param("exchangeId") Long exchangeId, @Param("direction") String direction,
                               @Param("materialId") Long materialId, @Param("quantity") Integer quantity,
                               @Param("unitPrice") BigDecimal unitPrice, @Param("subtotal") BigDecimal subtotal);

    // ===== 销售换货（订单驱动：草稿/审批/完成） =====
    /** 换货单列表（含客户名，支持单号/客户/订单号/状态/审批人/创建时间范围筛选） */
    List<Map<String, Object>> selectSaleExchangeList(@Param("exchangeNo") String exchangeNo, @Param("customerName") String customerName,
                                                     @Param("orderNo") String orderNo, @Param("status") String status,
                                                     @Param("approveBy") String approveBy, @Param("beginTime") String beginTime,
                                                     @Param("endTime") String endTime);
    /** 换货单详情（含双向明细，草稿回显/审批展示用） */
    Map<String, Object> selectSaleExchangeHeader(@Param("exchangeId") Long exchangeId);
    List<Map<String, Object>> selectSaleExchangeItems(@Param("exchangeId") Long exchangeId);
    /** 草稿保存：插头（status=4） */
    int insertSaleExchangeDraft(SaleExchangeRequest req);
    /** 草稿更新：改头（草稿4/已驳回2 可改，改后回草稿态） */
    int updateSaleExchangeDraft(SaleExchangeRequest req);
    /** 提交审批：草稿(4)/已驳回(2) → 待审批(0)，不过账 */
    int submitSaleExchange(SaleExchangeRequest req);
    /** 审批：待审批(0) → 已完成(1)/已驳回(2)，回写审批人/意见/时间 */
    int approveSaleExchange(@Param("exchangeId") Long exchangeId, @Param("targetStatus") String targetStatus,
                            @Param("approveOpinion") String approveOpinion, @Param("approveBy") String approveBy);
    int deleteSaleExchangeItems(@Param("exchangeId") Long exchangeId);
    int deleteSaleExchangeDraft(@Param("exchangeId") Long exchangeId);
    /** 状态校验：须存在且未删除 */
    Map<String, Object> selectSaleExchangeForSubmit(@Param("exchangeId") Long exchangeId);
    /** 一键出入库后标记已过账 */
    int markExchangePosted(@Param("exchangeId") Long exchangeId, @Param("operName") String operName);
    /** 换货差额退款：累加已退金额 */
    int addExchangeRefund(@Param("exchangeId") Long exchangeId, @Param("amount") BigDecimal amount,
                          @Param("refundDate") java.util.Date refundDate, @Param("operName") String operName);
    /** 订单下有效换货单号（审批通过/已完成且未冲红），用于冲红前拦截 */
    List<String> selectActiveExchangeNosByOrderId(@Param("orderId") Long orderId);

    /** 作废换货单：状态置 9（已作废），记录作废原因 */
    int markExchangeVoid(@Param("exchangeId") Long exchangeId, @Param("operName") String operName,
                         @Param("reason") String reason);

    // ===== 进货 =====
    int insertPurchaseBilling(PurchaseBillingRequest req);
    Long selectPurchaseBillIdByNo(@Param("billNo") String billNo);
    int insertPurchaseBillingItem(@Param("billId") Long billId, @Param("materialId") Long materialId,
                                  @Param("quantity") Integer quantity, @Param("unitPrice") BigDecimal unitPrice,
                                  @Param("subtotal") BigDecimal subtotal);
}
