package com.ruoyi.mk.mapper;

import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 客户应收台账 Mapper（纯查询聚合）
 *
 * @author ruoyi
 */
public interface MkCustomerArMapper
{
    /** 应收余额表：每客户 累计应收/累计已收/当前剩余应收（支持列头排序） */
    public List<Map<String, Object>> selectArBalanceList(@Param("customerName") String customerName,
                                                         @Param("sortField") String sortField,
                                                         @Param("sortOrder") String sortOrder);

    /** 某客户的应收明细（逐笔收款计划：应收/已收/未收/账龄） */
    public List<Map<String, Object>> selectArDetailByCustomer(@Param("customerId") Long customerId);

    /** 收款流水查询（收款管理中已确认的收款记录） */
    public List<Map<String, Object>> selectReceiptList(@Param("customerId") Long customerId);
}
