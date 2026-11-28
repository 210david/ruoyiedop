package com.ruoyi.safety.stats;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Arrays;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.common.stats.IModuleStatsProvider;
import com.ruoyi.common.stats.MetricValue;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.safety.mapper.SafetyStatsMapper;

/**
 * 安全域 BI 指标提供者（决策支持模块统一接入）
 *
 * 提供指标：SAFETY_RECT_RATE
 *
 * @author ruoyi
 */
@Component
public class SafetyStatsProvider implements IModuleStatsProvider
{
    private static final List<String> SUPPORTED = Arrays.asList("SAFETY_RECT_RATE");

    @Autowired
    private SafetyStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "safety";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return SUPPORTED;
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        if (!"SAFETY_RECT_RATE".equals(metricCode))
        {
            return null;
        }
        MetricValue mv = new MetricValue();
        mv.setMetricCode(metricCode);
        mv.setMetricDate(metricDate);
        mv.setDeptId(null);
        mv.setUnit("%");
        mv.setDataFlag("real");

        long due = statsMapper.countRectifyDue();
        if (due <= 0)
        {
            mv.setValue(null);
            return mv;
        }
        long rectified = statsMapper.countRectified();
        mv.setValue(BigDecimal.valueOf(rectified * 100L)
                .divide(BigDecimal.valueOf(due), 2, RoundingMode.HALF_UP));
        return mv;
    }
}
