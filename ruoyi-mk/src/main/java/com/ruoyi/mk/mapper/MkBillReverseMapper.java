package com.ruoyi.mk.mapper;

import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 单据冲红 Mapper（查原单、镜像负数单写入、已冲红标记）
 *
 * @author ruoyi
 */
public interface MkBillReverseMapper
{
    /** 查原单金额（按业务类型路由） */
    Map<String, Object> selectOrigBill(@Param("bizType") String bizType, @Param("origNo") String origNo);

    /** 是否已冲红 */
    int countReversed(@Param("bizType") String bizType, @Param("origNo") String origNo);

    int insertReverse(@Param("reverseNo") String reverseNo, @Param("bizType") String bizType,
                      @Param("origNo") String origNo, @Param("amount") java.math.BigDecimal amount,
                      @Param("reason") String reason, @Param("operName") String operName);

    /** 原单打"已冲红"标记（各单据 is_reversed 字段） */
    int markOrigReversed(@Param("bizType") String bizType, @Param("origNo") String origNo);

    /** 按换货单号查关联订单ID（冲红后重算换货差额用） */
    Long selectExchangeOrderIdByNo(@Param("exchangeNo") String exchangeNo);

    // ===== 销货冲红：负数出库单 + 库存回补 =====
    /** 查原销货出库单明细（含批次） */
    List<Map<String, Object>> selectOutboundDetails(@Param("orderNo") String orderNo);

    int insertOutboundReverse(@Param("orderNo") String orderNo, @Param("warehouseId") Long warehouseId,
                              @Param("totalQty") java.math.BigDecimal totalQty, @Param("remark") String remark, @Param("operName") String operName);

    Long selectOutboundIdByNo(@Param("orderNo") String orderNo);

    int insertOutboundReverseDetail(@Param("orderId") Long orderId, @Param("materialId") Long materialId,
                                    @Param("materialCode") String materialCode, @Param("materialName") String materialName,
                                    @Param("specModel") String specModel, @Param("unit") String unit,
                                    @Param("batchNo") String batchNo, @Param("qty") java.math.BigDecimal qty);

    /** 库存回补（出库冲红 = 加回；入库冲红 = 扣回） */
    int reverseStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                     @Param("batchNo") String batchNo, @Param("qty") java.math.BigDecimal qty, @Param("operName") String operName);

    int reverseStockInsert(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                           @Param("batchNo") String batchNo, @Param("qty") java.math.BigDecimal qty, @Param("operName") String operName);

    int insertInventoryLog(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                           @Param("batchNo") String batchNo, @Param("qty") java.math.BigDecimal qty,
                           @Param("refOrderNo") String refOrderNo, @Param("operName") String operName,
                           @Param("changeType") String changeType, @Param("remarkTxt") String remarkTxt);

    // ===== 退货冲红：退货行回退入库 =====
    List<Map<String, Object>> selectReturnItems(@Param("returnNo") String returnNo);

    // ===== 换货冲红：换入退回+换出回补 =====
    List<Map<String, Object>> selectExchangeItems(@Param("exchangeNo") String exchangeNo);

    Map<String, Object> selectExchangeHeader(@Param("exchangeNo") String exchangeNo);

    // ===== 进货冲红：入库回退 + 应付冲减 =====
    List<Map<String, Object>> selectPurchaseItems(@Param("billNo") String billNo);

    Map<String, Object> selectPurchaseHeader(@Param("billNo") String billNo);

    /** 应付冲减（退货冲红退款 / 进货冲红减应付） */
    void insertApNegative(@Param("supplierId") Long supplierId, @Param("refType") String refType,
                          @Param("refNo") String refNo, @Param("amount") java.math.BigDecimal amount,
                          @Param("remark") String remark, @Param("operName") String operName);

    // ===== 冲红红字出入库单（退货/换货/进货业务单据镜像） =====
    /** 按备注前缀查原入库单（未红冲） */
    List<Map<String, Object>> selectInboundOrdersByRemark(@Param("remarkPrefix") String remarkPrefix);

    /** 以原入库单为模板生成红字入库单（数量/金额取负） */
    int insertInboundReverse(@Param("origOrderNo") String origOrderNo, @Param("operName") String operName,
                             @Param("remark") String remark);

    Long selectInboundIdByNo(@Param("orderNo") String orderNo);

    int insertInboundReverseDetails(@Param("origOrderId") Long origOrderId, @Param("redOrderId") Long redOrderId,
                                    @Param("operName") String operName);

    int markInboundReversed(@Param("orderNo") String orderNo);

    /** 按备注前缀查原出库单（未红冲） */
    List<Map<String, Object>> selectOutboundOrdersByRemark(@Param("remarkPrefix") String remarkPrefix);

    /** 以原出库单为模板生成红字出库单（数量取负） */
    int insertOutboundReverseByOrder(@Param("origOrderNo") String origOrderNo, @Param("operName") String operName,
                                     @Param("remark") String remark);

    int insertOutboundReverseDetailsByOrder(@Param("origOrderId") Long origOrderId, @Param("redOrderId") Long redOrderId,
                                            @Param("operName") String operName);

    int markOutboundReversed(@Param("orderNo") String orderNo);
}
