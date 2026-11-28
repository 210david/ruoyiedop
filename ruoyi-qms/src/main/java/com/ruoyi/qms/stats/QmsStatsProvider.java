package com.ruoyi.qms.stats;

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
import com.ruoyi.qms.mapper.QmsStatsMapper;

/**
 * 质量域 BI 指标提供者（决策支持模块统一接入）
 *
 * 提供指标：QMS_PASS_RATE / QMS_NCR_OPEN / QMS_CAPA_RATE
 *
 * @author ruoyi
 */
@Component
public class QmsStatsProvider implements IModuleStatsProvider
{
    private static final List<String> SUPPORTED = Arrays.asList(
            "QMS_PASS_RATE", "QMS_NCR_OPEN", "QMS_CAPA_RATE");

    @Autowired
    private QmsStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "qms";
    }

    @Override
    public List<String> supportedMetricCodes()
    {
        return SUPPORTED;
    }

    @Override
    public MetricValue getMetric(String metricCode, Date metricDate, Long deptId)
    {
        MetricValue mv = new MetricValue();
        mv.setMetricCode(metricCode);
        mv.setMetricDate(metricDate);
        mv.setDeptId(null);
        mv.setDataFlag("real");

        switch (metricCode)
        {
            case "QMS_PASS_RATE":
            {
                mv.setUnit("%");
                long judged = statsMapper.countJudged();
                if (judged <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                long pass = statsMapper.countPass();
                mv.setValue(BigDecimal.valueOf(pass * 100L)
                        .divide(BigDecimal.valueOf(judged), 2, RoundingMode.HALF_UP));
                return mv;
            }
            case "QMS_NCR_OPEN":
            {
                mv.setUnit("条");
                long open = statsMapper.countNcrOpen();
                mv.setValue(open > 0 ? BigDecimal.valueOf(open) : null);
                return mv;
            }
            case "QMS_CAPA_RATE":
            {
                mv.setUnit("%");
                long total = statsMapper.countCapa();
                if (total <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                long closed = statsMapper.countCapaClosed();
                mv.setValue(BigDecimal.valueOf(closed * 100L)
                        .divide(BigDecimal.valueOf(total), 2, RoundingMode.HALF_UP));
                return mv;
            }
            default:
                return null;
        }
    }
}
