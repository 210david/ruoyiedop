package com.ruoyi.mk.mapper;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.mk.domain.billing.SupplierPaymentRequest;

/**
 * 供应商应付台账 Mapper（纯查询聚合 + 付款核销写入）
 *
 * @author ruoyi
 */
public interface MkSupplierApMapper
{
    /** 应付余额表：每供应商 累计应付/累计已付/当前余额 */
    public List<Map<String, Object>> selectApBalanceList(@Param("supplierName") String supplierName);

    /** 某供应商的应付明细（逐笔进货单：金额/已付/未付/账龄） */
    public List<Map<String, Object>> selectApDetailBySupplier(@Param("supplierId") Long supplierId);

    /** 付款流水查询 */
    public List<Map<String, Object>> selectPaymentList(@Param("supplierId") Long supplierId);

    /** 应付流水（全量，经营流水报表用） */
    public List<Map<String, Object>> selectApFlowList(@Param("supplierId") Long supplierId);

    /** 按单号查应付进货行 */
    public Map<String, Object> selectApById(@Param("apId") Long apId);

    public int insertAp(@Param("supplierId") Long supplierId, @Param("refType") String refType,
                        @Param("refNo") String refNo, @Param("amount") BigDecimal amount,
                        @Param("remark") String remark, @Param("operName") String operName);

    public int insertPayment(@Param("paymentNo") String paymentNo, @Param("supplierId") Long supplierId,
                             @Param("payAmount") BigDecimal payAmount, @Param("payAccount") String payAccount,
                             @Param("remark") String remark, @Param("operName") String operName);

    public Long selectPaymentIdByNo(@Param("paymentNo") String paymentNo);

    public int insertPaymentItem(@Param("paymentId") Long paymentId, @Param("apId") Long apId, @Param("writeOffAmt") BigDecimal writeOffAmt);

    /** 累加进货行的已核销金额（含并发校验） */
    public int addPaidAmount(@Param("apId") Long apId, @Param("writeOffAmt") BigDecimal writeOffAmt);

    /** 查该供应商未付清的进货行 */
    public List<Map<String, Object>> selectUnpaidPurchases(@Param("supplierId") Long supplierId);
}
