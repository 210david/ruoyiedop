package com.ruoyi.mk.mapper;

import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 经营流水报表 Mapper（三层下钻：流水总览 → 客户/供应商下钻 → 单据明细，纯查询聚合）
 *
 * @author ruoyi
 */
public interface MkBillFlowMapper
{
    /** 第一层：经营流水总览（销货/退货/换货/进货/冲红/付款，UNION 视图；redFilter：normal仅正常 reverse仅冲红） */
    public List<Map<String, Object>> selectFlowList(@Param("beginDate") String beginDate, @Param("endDate") String endDate,
                                                    @Param("billType") String billType, @Param("keyword") String keyword,
                                                    @Param("goods") String goods, @Param("redFilter") String redFilter,
                                                    @Param("billNos") String billNos);

    /** 第二层：某客户全部单据流水 */
    public List<Map<String, Object>> selectCustomerFlow(@Param("customerId") Long customerId,
                                                        @Param("beginDate") String beginDate, @Param("endDate") String endDate);

    /** 客户期间汇总：销售额/退货额/净销售额/单据笔数 */
    public Map<String, Object> selectCustomerSummary(@Param("customerId") Long customerId,
                                                     @Param("beginDate") String beginDate, @Param("endDate") String endDate);

    /** 供应商应付流水（复用 MkSupplierApMapper.selectApFlowList 亦可，此处按日期过滤） */
    public List<Map<String, Object>> selectSupplierFlow(@Param("supplierId") Long supplierId,
                                                        @Param("beginDate") String beginDate, @Param("endDate") String endDate);
}
