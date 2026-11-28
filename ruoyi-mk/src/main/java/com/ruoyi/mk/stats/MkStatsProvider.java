package com.ruoyi.mk.stats;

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
import com.ruoyi.mk.mapper.MkStatsMapper;

/**
 * 营销域 BI 指标提供者（决策支持模块统一接入）
 *
 * 提供指标：MK_LEAD_CVR / MK_WIN_RATE / MK_SIG_AMT / MK_RCPT_AMT / OTC_CYCLE
 *
 * @author ruoyi
 */
@Component
public class MkStatsProvider implements IModuleStatsProvider
{
    private static final List<String> SUPPORTED = Arrays.asList(
            "MK_LEAD_CVR", "MK_WIN_RATE", "MK_SIG_AMT", "MK_RCPT_AMT", "OTC_CYCLE");

    private static final String FLAG_REAL = "real";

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
        return SUPPORTED;
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        String day = DateUtils.parseDateToStr("yyyy-MM-dd", metricDate);
        // 月度指标：指标日所在月（累积类指标按口径无日期过滤）
        String monthStart = day.substring(0, 8) + "01";
        String nextMonthStart = firstDayOfNextMonth(metricDate);

        MetricValue mv = new MetricValue();
        mv.setMetricCode(metricCode);
        mv.setMetricDate(metricDate);
        mv.setDeptId(null);
        mv.setDataFlag(FLAG_REAL);

        switch (metricCode)
        {
            case "MK_LEAD_CVR":
            {
                long total = statsMapper.countLeads();
                if (total <= 0)
                {
                    mv.setValue(null);
                    mv.setUnit("%");
                    return mv;
                }
                long converted = statsMapper.countConvertedLeads();
                mv.setUnit("%");
                mv.setValue(rate(converted, total));
                return mv;
            }
            case "MK_WIN_RATE":
            {
                long won = statsMapper.countOppWon();
                long lost = statsMapper.countOppLost();
                long closed = won + lost;
                if (closed <= 0)
                {
                    mv.setValue(null);
                    mv.setUnit("%");
                    return mv;
                }
                mv.setUnit("%");
                mv.setValue(rate(won, closed));
                return mv;
            }
            case "MK_SIG_AMT":
            {
                mv.setUnit("元");
                mv.setValue(statsMapper.sumSignedAmount(monthStart, nextMonthStart));
                return mv;
            }
            case "MK_RCPT_AMT":
            {
                mv.setUnit("元");
                mv.setValue(statsMapper.sumReceivedAmount(monthStart, nextMonthStart));
                return mv;
            }
            case "OTC_CYCLE":
            {
                BigDecimal avg = statsMapper.avgOtcCycle(monthStart, nextMonthStart);
                mv.setUnit("天");
                mv.setValue(avg == null ? null : avg.setScale(1, RoundingMode.HALF_UP));
                return mv;
            }
            default:
                return null;
        }
    }

    private BigDecimal rate(long numerator, long denominator)
    {
        return BigDecimal.valueOf(numerator * 100L)
                .divide(BigDecimal.valueOf(denominator), 2, RoundingMode.HALF_UP);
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
