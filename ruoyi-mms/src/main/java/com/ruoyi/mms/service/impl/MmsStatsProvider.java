package com.ruoyi.mms.service.impl;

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
import com.ruoyi.mms.mapper.MmsStatsMapper;

/**
 * 生产决策支持指标提供者（MmsStatsProvider）
 *
 * 支撑指标：MMS_WO_RATE 工单完成率 / MMS_EXCEPTION 生产异常单数 /
 * DMS_OEE 设备综合效率（数据源 mms_oee_snapshot，估算口径，口径详见 bi_metric_dict）。
 *
 * @author ruoyi
 */
@Component("mmsStatsProvider")
public class MmsStatsProvider implements IModuleStatsProvider
{
    @Autowired
    private MmsStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "mms";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return Arrays.asList("MMS_WO_RATE", "MMS_EXCEPTION", "DMS_OEE");
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        Date monthStart = StatsDateUtils.monthStart(metricDate);
        Date dayEnd = StatsDateUtils.nextDayStart(metricDate);
        BigDecimal value = null;
        String unit = null;
        String dataFlag = "real";

        switch (metricCode)
        {
            case "MMS_WO_RATE":
            {
                Map<String, Object> cnt = statsMapper.selectWorkOrderCount();
                value = cnt == null ? null
                        : StatsDateUtils.toPercent(asLong(cnt.get("finished")), asLong(cnt.get("valid")));
                unit = "%";
                break;
            }
            case "MMS_EXCEPTION":
                value = asDecimal(statsMapper.selectAbnormalCount(monthStart, dayEnd));
                unit = "个";
                break;
            case "DMS_OEE":
                value = statsMapper.selectOeeAvg(monthStart, dayEnd);
                if (value != null)
                {
                    value = value.setScale(2, java.math.RoundingMode.HALF_UP);
                }
                unit = "%";
                dataFlag = "estimate";
                break;
            default:
                return null;
        }
        return new MetricValue(metricCode, metricDate, deptId, value, unit, dataFlag);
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
