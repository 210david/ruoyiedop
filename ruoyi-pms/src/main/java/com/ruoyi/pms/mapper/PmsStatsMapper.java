package com.ruoyi.pms.mapper;

import java.math.BigDecimal;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 决策支持 BI 指标统计 Mapper（采购域）
 *
 * 指标口径（bi_metric_dict.caliber_desc）：
 * - PMS_ONTIME_RATE 全量累计：按期到货订单 / 已到货订单
 *   （pms_order_status 4=部分到货 5=已完成 视为已到货，按 actual_delivery_date <= expect_delivery_date）
 * - PMS_TOP_SUP 当月：Top5 供应商采购金额占比（按 order_date 归月）
 *
 * @author ruoyi
 */
@Mapper
public interface PmsStatsMapper
{
    /** 全量累计，无日期过滤（指标口径：取全部已到货订单） */
    @Select("SELECT COUNT(*) FROM pms_purchase_order WHERE del_flag = '0' AND status IN ('4', '5')")
    long countArrived();

    @Select("SELECT COUNT(*) FROM pms_purchase_order WHERE del_flag = '0' " +
            "AND status IN ('4', '5') AND actual_delivery_date IS NOT NULL " +
            "AND actual_delivery_date <= expect_delivery_date")
    long countOntime();

    @Select("SELECT IFNULL(SUM(total_amount), 0) FROM pms_purchase_order WHERE del_flag = '0' " +
            "AND order_date >= #{monthStart} AND order_date < #{nextMonthStart}")
    BigDecimal sumMonthAmount(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);

    @Select("SELECT IFNULL(SUM(t.amt), 0) FROM ( " +
            "  SELECT SUM(total_amount) AS amt FROM pms_purchase_order " +
            "  WHERE del_flag = '0' AND order_date >= #{monthStart} AND order_date < #{nextMonthStart} " +
            "  GROUP BY supplier_id ORDER BY amt DESC LIMIT 5 " +
            ") t")
    BigDecimal sumTop5Amount(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);
}
