package com.ruoyi.mk.mapper;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 供应商应付台账 Mapper（纯查询聚合 + 进货应付写入）
 *
 * @author ruoyi
 */
public interface MkSupplierApMapper
{
    /** 应付余额表：每供应商 累计应付/累计已付/当前余额（支持列头排序） */
    public List<Map<String, Object>> selectApBalanceList(@Param("supplierName") String supplierName,
                                                         @Param("sortField") String sortField,
                                                         @Param("sortOrder") String sortOrder);

    /** 某供应商的应付明细（逐笔进货单：金额/已付/未付/账龄） */
    public List<Map<String, Object>> selectApDetailBySupplier(@Param("supplierId") Long supplierId);

    /** 付款流水查询 */
    public List<Map<String, Object>> selectPaymentList(@Param("supplierId") Long supplierId);

    /** 应付流水（全量，经营流水报表用） */
    public List<Map<String, Object>> selectApFlowList(@Param("supplierId") Long supplierId);

    public int insertAp(@Param("supplierId") Long supplierId, @Param("refType") String refType,
                        @Param("refNo") String refNo, @Param("amount") BigDecimal amount,
                        @Param("remark") String remark, @Param("operName") String operName);
}
