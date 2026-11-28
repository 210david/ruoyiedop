package com.ruoyi.pms.stats;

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
import com.ruoyi.pms.mapper.PmsStatsMapper;

/**
 * 采购域 BI 指标提供者（决策支持模块统一接入）
 *
 * 提供指标：PMS_ONTIME_RATE / PMS_TOP_SUP
 *
 * @author ruoyi
 */
@Component
public class PmsStatsProvider implements IModuleStatsProvider
{
    private static final List<String> SUPPORTED = Arrays.asList("PMS_ONTIME_RATE", "PMS_TOP_SUP");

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
        mv.setUnit("%");
        mv.setDataFlag("real");

        switch (metricCode)
        {
            case "PMS_ONTIME_RATE":
            {
                long arrived = statsMapper.countArrived();
                if (arrived <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                long ontime = statsMapper.countOntime();
                mv.setValue(BigDecimal.valueOf(ontime * 100L)
                        .divide(BigDecimal.valueOf(arrived), 2, RoundingMode.HALF_UP));
                return mv;
            }
            case "PMS_TOP_SUP":
            {
                BigDecimal total = statsMapper.sumMonthAmount(monthStart, nextMonthStart);
                if (total == null || total.compareTo(BigDecimal.ZERO) <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                BigDecimal top5 = statsMapper.sumTop5Amount(monthStart, nextMonthStart);
                mv.setValue(top5.multiply(BigDecimal.valueOf(100))
                        .divide(total, 2, RoundingMode.HALF_UP));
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
