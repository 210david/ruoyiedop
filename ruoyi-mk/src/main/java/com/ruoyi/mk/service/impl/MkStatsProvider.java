package com.ruoyi.mk.service.impl;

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
import com.ruoyi.mk.mapper.MkStatsMapper;

/**
 * 营销决策支持指标提供者（MkStatsProvider）
 *
 * 支撑指标：MK_SIG_AMT 月签约额 / MK_RCPT_AMT 月回款额 / MK_WIN_RATE 商机赢单率 /
 * MK_LEAD_CVR 线索转化率 / OTC_CYCLE 现金周期（口径详见 bi_metric_dict）。
 *
 * @author ruoyi
 */
@Component("mkStatsProvider")
public class MkStatsProvider implements IModuleStatsProvider
{
    @Autowired
    private MkStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "mk";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return Arrays.asList("MK_SIG_AMT", "MK_RCPT_AMT", "MK_WIN_RATE", "MK_LEAD_CVR", "OTC_CYCLE");
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        Date monthStart = StatsDateUtils.monthStart(metricDate);
        Date dayEnd = StatsDateUtils.nextDayStart(metricDate);
        BigDecimal value = null;
        String unit = null;

        switch (metricCode)
        {
            case "MK_SIG_AMT":
                value = statsMapper.selectSigAmount(monthStart, dayEnd);
                unit = "元";
                break;
            case "MK_RCPT_AMT":
                value = statsMapper.selectReceiptAmount(monthStart, dayEnd);
                unit = "元";
                break;
            case "MK_WIN_RATE":
            {
                Map<String, Object> cnt = statsMapper.selectOppWinCount();
                value = cnt == null ? null
                        : StatsDateUtils.toPercent(asLong(cnt.get("win")), asLong(cnt.get("closed")));
                unit = "%";
                break;
            }
            case "MK_LEAD_CVR":
            {
                Map<String, Object> cnt = statsMapper.selectLeadConvertCount();
                value = cnt == null ? null
                        : StatsDateUtils.toPercent(asLong(cnt.get("converted")), asLong(cnt.get("total")));
                unit = "%";
                break;
            }
            case "OTC_CYCLE":
                value = statsMapper.selectOtcCycleAvg(dayEnd);
                if (value != null)
                {
                    value = value.setScale(2, java.math.RoundingMode.HALF_UP);
                }
                unit = "天";
                break;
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
}
