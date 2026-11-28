package com.ruoyi.wms.stats;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Arrays;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.common.stats.IModuleStatsProvider;
import com.ruoyi.common.stats.MetricValue;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.wms.mapper.WmsBiStatsMapper;

/**
 * 仓储域 BI 指标提供者（决策支持模块统一接入）
 *
 * 提供指标：WMS_ALERT_CNT / WMS_SLOW_AMT / WMS_TURNOVER
 *
 * @author ruoyi
 */
@Component
public class WmsStatsProvider implements IModuleStatsProvider
{
    private static final List<String> SUPPORTED = Arrays.asList(
            "WMS_ALERT_CNT", "WMS_SLOW_AMT", "WMS_TURNOVER");

    private static final long SLOW_MOVING_DAYS = 90;

    @Autowired
    private WmsBiStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "wms";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return SUPPORTED;
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        String day = DateUtils.parseDateToStr("yyyy-MM-dd", metricDate);
        String monthStart = day.substring(0, 8) + "01";
        String nextMonthStart = firstDayOfNextMonth(metricDate);

        MetricValue mv = new MetricValue();
        mv.setMetricCode(metricCode);
        mv.setMetricDate(metricDate);
        mv.setDeptId(null);
        mv.setDataFlag("real");

        switch (metricCode)
        {
            case "WMS_ALERT_CNT":
            {
                mv.setUnit("条");
                long alerts = statsMapper.countLowStock() + statsMapper.countOverStock()
                        + statsMapper.countNearExpiry() + statsMapper.countExpired();
                mv.setValue(alerts > 0 ? BigDecimal.valueOf(alerts) : null);
                return mv;
            }
            case "WMS_SLOW_AMT":
            {
                mv.setUnit("元");
                BigDecimal slow = statsMapper.sumSlowMovingAmount(day);
                mv.setValue(slow != null && slow.compareTo(BigDecimal.ZERO) > 0 ? slow : null);
                return mv;
            }
            case "WMS_TURNOVER":
            {
                mv.setUnit("次");
                BigDecimal inventoryAmount = statsMapper.sumInventoryAmount();
                if (inventoryAmount == null || inventoryAmount.compareTo(BigDecimal.ZERO) <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                BigDecimal outboundCost = statsMapper.sumOutboundCost(monthStart, nextMonthStart);
                mv.setValue(outboundCost.divide(inventoryAmount, 2, RoundingMode.HALF_UP));
                return mv;
            }
            default:
                return null;
        }
    }

    private String firstDayOfNextMonth(Date date)
    {
        Calendar c = Calendar.getInstance();
        c.setTime(date);
        c.set(Calendar.DAY_OF_MONTH, 1);
        c.add(Calendar.MONTH, 1);
        return DateUtils.parseDateToStr("yyyy-MM-dd", c.getTime());
    }
}
