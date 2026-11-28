package com.ruoyi.hr.stats;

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
import com.ruoyi.hr.mapper.HrBiStatsMapper;

/**
 * 人力域 BI 指标提供者（决策支持模块统一接入）
 *
 * 提供指标：HR_HEADCOUNT / HR_LEAVE_RATE / HR_COST_RATIO
 *
 * @author ruoyi
 */
@Component
public class HrStatsProvider implements IModuleStatsProvider
{
    private static final List<String> SUPPORTED = Arrays.asList(
            "HR_HEADCOUNT", "HR_LEAVE_RATE", "HR_COST_RATIO");

    @Autowired
    private HrBiStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "hr";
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
        String yearMonth = day.substring(0, 7);

        MetricValue mv = new MetricValue();
        mv.setMetricCode(metricCode);
        mv.setMetricDate(metricDate);
        mv.setDeptId(null);
        mv.setDataFlag("real");

        switch (metricCode)
        {
            case "HR_HEADCOUNT":
            {
                mv.setUnit("人");
                long headcount = statsMapper.countHeadcountAsOf(day);
                mv.setValue(headcount > 0 ? BigDecimal.valueOf(headcount) : null);
                return mv;
            }
            case "HR_LEAVE_RATE":
            {
                mv.setUnit("%");
                long base = statsMapper.countHeadcountAtMonthStart(monthStart);
                if (base <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                long leavers = statsMapper.countLeavers(monthStart, nextMonthStart);
                mv.setValue(BigDecimal.valueOf(leavers * 100L)
                        .divide(BigDecimal.valueOf(base), 2, RoundingMode.HALF_UP));
                return mv;
            }
            case "HR_COST_RATIO":
            {
                mv.setUnit("%");
                BigDecimal laborCost = statsMapper.sumLaborCost(yearMonth);
                if (laborCost == null || laborCost.compareTo(BigDecimal.ZERO) <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                BigDecimal output = statsMapper.sumFinishedOutput(monthStart, nextMonthStart);
                if (output == null || output.compareTo(BigDecimal.ZERO) <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                mv.setValue(laborCost.multiply(BigDecimal.valueOf(100))
                        .divide(output, 2, RoundingMode.HALF_UP));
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
