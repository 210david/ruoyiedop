package com.ruoyi.safety.service.impl;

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
import com.ruoyi.safety.mapper.SafetyStatsMapper;

/**
 * 安全决策支持指标提供者（SafetyStatsProvider）
 *
 * 支撑指标：SAFETY_RECT_RATE 隐患整改率 = 已整改（已闭环）/ 累计隐患（口径详见 bi_metric_dict）。
 *
 * @author ruoyi
 */
@Component("safetyStatsProvider")
public class SafetyStatsProvider implements IModuleStatsProvider
{
    @Autowired
    private SafetyStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "safety";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return Arrays.asList("SAFETY_RECT_RATE");
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        if (!"SAFETY_RECT_RATE".equals(metricCode))
        {
            return null;
        }
        Map<String, Object> cnt = statsMapper.selectHazardCount();
        BigDecimal value = cnt == null ? null
                : StatsDateUtils.toPercent(asLong(cnt.get("rectified")), asLong(cnt.get("total")));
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
