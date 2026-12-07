package com.ruoyi.bid.mapper;

import java.util.Map;

/**
 * 投标决策支持统计 Mapper（供 BidStatsProvider 使用）
 *
 * @author ruoyi
 */
public interface BidStatsMapper
{
    /**
     * 投标项目计数（BID_WIN_RATE）：{win: 中标数(7), decided: 已出结果数（7中标/8未中标/9废标流标）}
     */
    Map<String, Object> selectBidProjectCount();
}
