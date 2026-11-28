package com.ruoyi.bid.mapper;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 决策支持 BI 指标统计 Mapper（投标域）
 *
 * 指标口径（bi_metric_dict.caliber_desc）：
 * - BID_WIN_RATE 全量累计：中标 / (中标+未中标+废标流标)
 *   （bid_project_status：7=中标 8=未中标 9=废标/流标）
 *
 * @author ruoyi
 */
@Mapper
public interface BidStatsMapper
{
    /** 全量累计，无日期过滤（指标口径：取全部历史项目） */
    @Select("SELECT COUNT(*) FROM bid_project WHERE del_flag = '0' AND status IN ('7', '8', '9')")
    long countDecided();

    @Select("SELECT COUNT(*) FROM bid_project WHERE del_flag = '0' AND status = '7'")
    long countWon();
}
