package com.ruoyi.bid.service.impl;

import java.math.BigDecimal;
import java.util.Arrays;
import java.util.Date;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.common.stats.IModuleStatsProvider;
import com.ruoyi.common.stats.MetricValue;
import com.ruoyi.common.stats.StatsDateUtils;
import com.ruoyi.bid.mapper.BidStatsMapper;

/**
 * 投标决策支持指标提供者（BidStatsProvider）
 *
 * 支撑指标：BID_WIN_RATE 中标率 = 中标项目 / 已出结果项目（口径详见 bi_metric_dict）。
 *
 * @author ruoyi
 */
@Component("bidStatsProvider")
public class BidStatsProvider implements IModuleStatsProvider
{
    @Autowired
    private BidStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "bid";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return Arrays.asList("BID_WIN_RATE");
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        if (!"BID_WIN_RATE".equals(metricCode))
        {
            return null;
        }
        Map<String, Object> cnt = statsMapper.selectBidProjectCount();
        BigDecimal value = cnt == null ? null
                : StatsDateUtils.toPercent(asLong(cnt.get("win")), asLong(cnt.get("decided")));
        return new MetricValue(metricCode, metricDate, deptId, value, "%", "real");
    }

    private long asLong(Object v)
    {
        if (v == null)
        {
            return 0L;
        }
        if (v instanceof Number)
        {
            return ((Number) v).longValue();
        }
        return Long.parseLong(v.toString());
    }
}
