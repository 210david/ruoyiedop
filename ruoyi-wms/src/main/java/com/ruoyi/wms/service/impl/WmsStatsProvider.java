package com.ruoyi.wms.service.impl;

import java.math.BigDecimal;
import java.util.Arrays;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.common.stats.IModuleStatsProvider;
import com.ruoyi.common.stats.MetricValue;
import com.ruoyi.common.stats.StatsDateUtils;
import com.ruoyi.wms.mapper.WmsStatsMapper;

/**
 * 仓储决策支持指标提供者（WmsStatsProvider）
 *
 * 支撑指标：WMS_TURNOVER 库存周转率 / WMS_ALERT_CNT 库存预警数 /
 * WMS_SLOW_AMT 呆滞库存金额（口径详见 bi_metric_dict）。
 *
 * @author ruoyi
 */
@Component("wmsStatsProvider")
public class WmsStatsProvider implements IModuleStatsProvider
{
    @Autowired
    private WmsStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "wms";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return Arrays.asList("WMS_TURNOVER", "WMS_ALERT_CNT", "WMS_SLOW_AMT");
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        BigDecimal value = null;
        String unit = null;

        switch (metricCode)
        {
            case "WMS_TURNOVER":
            {
                Date monthStart = StatsDateUtils.monthStart(metricDate);
                Date dayEnd = StatsDateUtils.nextDayStart(metricDate);
                BigDecimal outboundCost = statsMapper.selectOutboundCost(monthStart, dayEnd);
                BigDecimal inventoryAmount = statsMapper.selectInventoryAmount();
                if (outboundCost != null && inventoryAmount != null
                        && inventoryAmount.compareTo(BigDecimal.ZERO) > 0)
                {
                    value = outboundCost.multiply(BigDecimal.valueOf(100))
                            .divide(inventoryAmount, 2, java.math.RoundingMode.HALF_UP);
                }
                unit = "%";
                break;
            }
            case "WMS_ALERT_CNT":
                value = asDecimal(statsMapper.selectStockAlertCount());
                unit = "个";
                break;
            case "WMS_SLOW_AMT":
                value = statsMapper.selectSlowStockAmount(StatsDateUtils.dayStart(metricDate));
                unit = "元";
                break;
            default:
                return null;
        }
        return new MetricValue(metricCode, metricDate, deptId, value, unit, "real");
    }

    private BigDecimal asDecimal(Long v)
    {
        return v == null ? null : BigDecimal.valueOf(v);
    }
}
