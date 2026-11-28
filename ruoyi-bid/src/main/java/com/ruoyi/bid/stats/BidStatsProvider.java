package com.ruoyi.bid.stats;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Arrays;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.bid.mapper.BidStatsMapper;
import com.ruoyi.common.stats.IModuleStatsProvider;
import com.ruoyi.common.stats.MetricValue;
import com.ruoyi.common.utils.DateUtils;

/**
 * 投标域 BI 指标提供者（决策支持模块统一接入）
 *
 * 提供指标：BID_WIN_RATE
 *
 * @author ruoyi
 */
@Component
public class BidStatsProvider implements IModuleStatsProvider
{
    private static final List<String> SUPPORTED = Arrays.asList("BID_WIN_RATE");

    @Autowired
    private BidStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "bid";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return SUPPORTED;
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        if (!"BID_WIN_RATE".equals(metricCode))
        {
            return null;
        }
        MetricValue mv = new MetricValue();
        mv.setMetricCode(metricCode);
        mv.setMetricDate(metricDate);
        mv.setDeptId(null);
        mv.setUnit("%");
        mv.setDataFlag("real");

        long decided = statsMapper.countDecided();
        if (decided <= 0)
        {
            mv.setValue(null);
            return mv;
        }
        long won = statsMapper.countWon();
        mv.setValue(BigDecimal.valueOf(won * 100L)
                .divide(BigDecimal.valueOf(decided), 2, RoundingMode.HALF_UP));
        return mv;
    }
}
