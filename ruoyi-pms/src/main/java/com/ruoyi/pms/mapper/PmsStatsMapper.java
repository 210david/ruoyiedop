package com.ruoyi.pms.mapper;

import java.math.BigDecimal;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 采购决策支持统计 Mapper（供 PmsStatsProvider 使用）
 *
 * 口径对应 bi_metric_dict：PMS_ONTIME_RATE / PMS_TOP_SUP。
 *
 * @author ruoyi
 */
public interface PmsStatsMapper
{
    /**
     * 订单行到货计数（PMS_ONTIME_RATE，订单行粒度）：已完成订单中，
     * {ontime: 按期到货订单行（实际到货≤合同交期）, total: 总订单行}
     */
    Map<String, Object> selectOrderLineOntimeCount();

    /**
     * 有效订单采购额合计（PMS_TOP_SUP 分母）
     */
    BigDecimal selectValidOrderAmount();

    /**
     * Top5 供应商采购额合计（PMS_TOP_SUP 分子，按供应商汇总取前五）
     */
    BigDecimal selectTopSupplierAmount();
}
