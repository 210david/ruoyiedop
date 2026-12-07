package com.ruoyi.qms.service.impl;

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
import com.ruoyi.qms.mapper.QmsStatsMapper;

/**
 * 质量决策支持指标提供者（QmsStatsProvider）
 *
 * 支撑指标：QMS_PASS_RATE 一次检验合格率 / QMS_NCR_OPEN 未关闭NCR数 /
 * QMS_CAPA_RATE CAPA按期关闭率（与 QMS 看板口径一致，详见 bi_metric_dict）。
 *
 * @author ruoyi
 */
@Component("qmsStatsProvider")
public class QmsStatsProvider implements IModuleStatsProvider
{
    @Autowired
    private QmsStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "qms";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return Arrays.asList("QMS_PASS_RATE", "QMS_NCR_OPEN", "QMS_CAPA_RATE");
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        BigDecimal value = null;
        String unit = null;

        switch (metricCode)
        {
            case "QMS_PASS_RATE":
            {
                Map<String, Object> cnt = statsMapper.selectInspCount();
                value = cnt == null ? null
                        : StatsDateUtils.toPercent(asLong(cnt.get("pass")), asLong(cnt.get("completed")));
                unit = "%";
                break;
            }
            case "QMS_NCR_OPEN":
                value = asDecimal(statsMapper.selectNcrOpenCount());
                unit = "个";
                break;
            case "QMS_CAPA_RATE":
            {
                Map<String, Object> cnt = statsMapper.selectCapaCount();
                value = cnt == null ? null
                        : StatsDateUtils.toPercent(asLong(cnt.get("closed")), asLong(cnt.get("total")));
                unit = "%";
                break;
            }
            default:
                return null;
        }
        return new MetricValue(metricCode, metricDate, deptId, value, unit, "real");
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

    private BigDecimal asDecimal(Long v)
    {
        return v == null ? null : BigDecimal.valueOf(v);
    }
}
