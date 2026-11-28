package com.ruoyi.mms.mapper;

import java.math.BigDecimal;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 决策支持 BI 指标统计 Mapper（生产域）
 *
 * 指标口径（bi_metric_dict.caliber_desc）：
 * - MMS_WO_RATE 全量累计：已完工工单 / 有效工单总数（不含草稿0、已作废6）
 * - MMS_EXCEPTION 当月：当月新增异常工单数（mms_abnormal 按 report_time 归月）
 *
 * @author ruoyi
 */
@Mapper
public interface MmsStatsMapper
{
    /** 全量累计，无日期过滤（指标口径：取全部历史工单） */
    @Select("SELECT COUNT(*) FROM mms_work_order WHERE del_flag = '0' AND status NOT IN ('0', '6')")
    long countValid();

    @Select("SELECT COUNT(*) FROM mms_work_order WHERE del_flag = '0' AND status = '3'")
    long countFinished();

    @Select("SELECT COUNT(*) FROM mms_abnormal WHERE del_flag = '0' " +
            "AND report_time >= #{monthStart} AND report_time < #{nextMonthStart}")
    long countAbnormal(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);
}
