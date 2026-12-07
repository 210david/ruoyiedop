package com.ruoyi.hr.service.impl;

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
import com.ruoyi.common.stats.StatsDateUtils;
import com.ruoyi.hr.mapper.HrStatsMapper;

/**
 * 人力资源决策支持指标提供者（HrStatsProvider）
 *
 * 支撑指标：HR_HEADCOUNT 在册人数 / HR_LEAVE_RATE 月离职率 /
 * HR_COST_RATIO 人工成本占比（分母=当月完工入库产值，口径详见 bi_metric_dict）。
 *
 * @author ruoyi
 */
@Component("hrStatsProvider")
public class HrStatsProvider implements IModuleStatsProvider
{
    @Autowired
    private HrStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "hr";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return Arrays.asList("HR_HEADCOUNT", "HR_LEAVE_RATE", "HR_COST_RATIO");
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        Date day = StatsDateUtils.dayStart(metricDate);
        Date monthStart = StatsDateUtils.monthStart(metricDate);
        Date dayEnd = StatsDateUtils.nextDayStart(metricDate);
        BigDecimal value = null;
        String unit = null;

        switch (metricCode)
        {
            case "HR_HEADCOUNT":
                value = asDecimal(statsMapper.selectHeadcountAt(day));
                unit = "人";
                break;
            case "HR_LEAVE_RATE":
            {
                Long leave = statsMapper.selectLeaveCount(monthStart, dayEnd);
                Long opening = statsMapper.selectHeadcountBefore(monthStart);
                if (leave != null && opening != null && opening > 0)
                {
                    value = BigDecimal.valueOf(leave * 100.0 / opening).setScale(2, RoundingMode.HALF_UP);
                }
                unit = "%";
                break;
            }
            case "HR_COST_RATIO":
            {
                String yearMonth = toYearMonth(day);
                BigDecimal cost = statsMapper.selectNetSalaryTotal(yearMonth);
                BigDecimal output = statsMapper.selectFinishOutputValue(monthStart, dayEnd);
                if (cost != null && output != null && output.compareTo(BigDecimal.ZERO) > 0)
                {
                    value = cost.multiply(BigDecimal.valueOf(100))
                            .divide(output, 2, RoundingMode.HALF_UP);
                }
                unit = "%";
                break;
            }
            default:
                return null;
        }
        return new MetricValue(metricCode, metricDate, deptId, value, unit, "real");
    }

    /** 格式化为 yyyy-MM（工资条按年月核算） */
    private String toYearMonth(Date day)
    {
        Calendar cal = Calendar.getInstance();
        cal.setTime(day);
        return String.format("%04d-%02d", cal.get(Calendar.YEAR), cal.get(Calendar.MONTH) + 1);
    }

    private BigDecimal asDecimal(Long v)
    {
        return v == null ? null : BigDecimal.valueOf(v);
    }
}
