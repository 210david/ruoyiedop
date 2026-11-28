package com.ruoyi.safety.mapper;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Select;

/**
 * 决策支持 BI 指标统计 Mapper（安全域）
 *
 * 指标口径（bi_metric_dict.caliber_desc）：全量累计，无日期过滤
 * - SAFETY_RECT_RATE 已整改隐患 / 应整改隐患总数
 *   （草稿0、待审批1、审批驳回2 不纳入分母；待整改3 整改中4 待验收5 已闭环6 超期未整改7 纳入，其中 6=已整改）
 *
 * @author ruoyi
 */
@Mapper
public interface SafetyStatsMapper
{
    @Select("SELECT COUNT(*) FROM biz_safety_hazard WHERE del_flag = '0' " +
            "AND hazard_status IN ('3', '4', '5', '6', '7')")
    long countRectifyDue();

    @Select("SELECT COUNT(*) FROM biz_safety_hazard WHERE del_flag = '0' AND hazard_status = '6'")
    long countRectified();
}
