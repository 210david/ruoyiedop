package com.ruoyi.pms.service.impl;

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
import com.ruoyi.pms.mapper.PmsStatsMapper;

/**
 * 采购决策支持指标提供者（PmsStatsProvider）
 *
 * 支撑指标：PMS_ONTIME_RATE 到货及时率（订单行粒度，按合同交期判定）/
 * PMS_TOP_SUP 供应商集中度（Top5 供应商采购额占比，口径详见 bi_metric_dict）。
 *
 * @author ruoyi
 */
@Component("pmsStatsProvider")
public class PmsStatsProvider implements IModuleStatsProvider
{
    @Autowired
    private PmsStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "pms";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return Arrays.asList("PMS_ONTIME_RATE", "PMS_TOP_SUP");
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        if (!"PMS_ONTIME_RATE".equals(metricCode) && !"PMS_TOP_SUP".equals(metricCode))
        {
            return null;
        }

        BigDecimal value;
        if ("PMS_ONTIME_RATE".equals(metricCode))
        {
            Map<String, Object> cnt = statsMapper.selectOrderLineOntimeCount();
            value = cnt == null ? null
                    : StatsDateUtils.toPercent(asLong(cnt.get("ontime")), asLong(cnt.get("total")));
        }
        else
        {
            BigDecimal total = statsMapper.selectValidOrderAmount();
            BigDecimal top5 = statsMapper.selectTopSupplierAmount();
            if (total == null || total.compareTo(BigDecimal.ZERO) <= 0 || top5 == null)
            {
                value = null;
            }
            else
            {
                value = top5.multiply(BigDecimal.valueOf(100))
                        .divide(total, 2, java.math.RoundingMode.HALF_UP);
            }
        }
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
