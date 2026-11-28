package com.ruoyi.dms.mapper;

import java.math.BigDecimal;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 决策支持 BI 指标统计 Mapper（设备域）
 *
 * 指标口径（bi_metric_dict.caliber_desc）：
 * - DMS_DOWN_HRS 当月：当月故障停机时长合计（dms_work_order order_type=0 故障报修，按 report_time 归月）
 * - DMS_OEE      当月估算：假设每台设备每日运行 16 小时，
 *                OEE = (16 × 设备数 × 当月天数 − 当月停机时长) / (16 × 设备数 × 当月天数)
 *
 * @author ruoyi
 */
@Mapper
public interface DmsStatsMapper
{
    @Select("SELECT IFNULL(SUM(downtime_duration), 0) FROM dms_work_order WHERE del_flag = '0' " +
            "AND order_type = '0' AND downtime_duration IS NOT NULL " +
            "AND report_time >= #{monthStart} AND report_time < #{nextMonthStart}")
    BigDecimal sumDownHours(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);

    @Select("SELECT COUNT(*) FROM dms_equipment WHERE del_flag = '0'")
    long countEquipment();

    /** 当月完工工单的良品率（用于 OEE 估算的质量因子） */
    @Select("SELECT IFNULL(SUM(qualified_qty), 0) FROM mms_work_order WHERE del_flag = '0' " +
            "AND status IN ('3', '4') AND actual_finish >= #{monthStart} AND actual_finish < #{nextMonthStart}")
    BigDecimal sumQualifiedQty(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);

    @Select("SELECT IFNULL(SUM(finished_qty), 0) FROM mms_work_order WHERE del_flag = '0' " +
            "AND status IN ('3', '4') AND actual_finish >= #{monthStart} AND actual_finish < #{nextMonthStart}")
    BigDecimal sumFinishedQty(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);
}
