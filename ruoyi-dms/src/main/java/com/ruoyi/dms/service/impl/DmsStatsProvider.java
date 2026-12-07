package com.ruoyi.dms.service.impl;

import java.math.BigDecimal;
import java.util.Arrays;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.common.stats.IModuleStatsProvider;
import com.ruoyi.common.stats.MetricValue;
import com.ruoyi.common.stats.StatsDateUtils;
import com.ruoyi.dms.mapper.DmsStatsMapper;

/**
 * 设备决策支持指标提供者（DmsStatsProvider）
 *
 * 支撑指标：DMS_DOWN_HRS 故障停机时长（当月故障工单停机时长合计，口径详见 bi_metric_dict）。
 * 注：DMS_OEE 数据源 mms_oee_snapshot 归属 MMS 模块，由 MmsStatsProvider 提供。
 *
 * @author ruoyi
 */
@Component("dmsStatsProvider")
public class DmsStatsProvider implements IModuleStatsProvider
{
    @Autowired
    private DmsStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "dms";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return Arrays.asList("DMS_DOWN_HRS");
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        if (!"DMS_DOWN_HRS".equals(metricCode))
        {
            return null;
        }
        BigDecimal value = statsMapper.selectDownHours(StatsDateUtils.monthStart(metricDate), StatsDateUtils.nextDayStart(metricDate));
        if (value != null)
        {
            value = value.setScale(2, java.math.RoundingMode.HALF_UP);
        }
        return new MetricValue(metricCode, metricDate, deptId, value, "小时", "real");
    }
}
