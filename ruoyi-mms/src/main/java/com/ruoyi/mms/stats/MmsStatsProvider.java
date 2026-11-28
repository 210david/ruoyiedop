package com.ruoyi.mms.stats;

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
import com.ruoyi.mms.mapper.MmsStatsMapper;

/**
 * 生产域 BI 指标提供者（决策支持模块统一接入）
 *
 * 提供指标：MMS_WO_RATE / MMS_EXCEPTION
 *
 * @author ruoyi
 */
@Component
public class MmsStatsProvider implements IModuleStatsProvider
{
    private static final List<String> SUPPORTED = Arrays.asList("MMS_WO_RATE", "MMS_EXCEPTION");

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
            case "MMS_WO_RATE":
            {
                mv.setUnit("%");
                long valid = statsMapper.countValid();
                if (valid <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                long finished = statsMapper.countFinished();
                mv.setValue(BigDecimal.valueOf(finished * 100L)
                        .divide(BigDecimal.valueOf(valid), 2, RoundingMode.HALF_UP));
                return mv;
            }
            case "MMS_EXCEPTION":
            {
                mv.setUnit("单");
                // 0 单异常也是有效数据，返回 0 而非 null
                mv.setValue(BigDecimal.valueOf(statsMapper.countAbnormal(monthStart, nextMonthStart)));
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
