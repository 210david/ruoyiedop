package com.ruoyi.dms.stats;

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
import com.ruoyi.dms.mapper.DmsStatsMapper;

/**
 * 设备域 BI 指标提供者（决策支持模块统一接入）
 *
 * 提供指标：DMS_DOWN_HRS / DMS_OEE
 *
 * @author ruoyi
 */
@Component
public class DmsStatsProvider implements IModuleStatsProvider
{
    private static final List<String> SUPPORTED = Arrays.asList("DMS_DOWN_HRS", "DMS_OEE");

    /** OEE 估算假设：每台设备每日运行 16 小时；性能开动率取经验值 85%（无实测采集） */
    private static final BigDecimal DAILY_RUN_HOURS = BigDecimal.valueOf(16);

    private static final BigDecimal PERFORMANCE_FACTOR = new BigDecimal("0.85");

    @Autowired
    private DmsStatsMapper statsMapper;

    @Override
    public String getModuleCode()
    {
        return "dms";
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
        int daysInMonth = daysInMonth(metricDate);

        MetricValue mv = new MetricValue();
        mv.setMetricCode(metricCode);
        mv.setMetricDate(metricDate);
        mv.setDeptId(null);
        mv.setUnit("小时");

        BigDecimal downHours = statsMapper.sumDownHours(monthStart, nextMonthStart);

        switch (metricCode)
        {
            case "DMS_DOWN_HRS":
            {
                mv.setDataFlag("real");
                mv.setValue(downHours != null && downHours.compareTo(BigDecimal.ZERO) > 0
                        ? downHours.setScale(1, RoundingMode.HALF_UP) : null);
                return mv;
            }
            case "DMS_OEE":
            {
                mv.setUnit("%");
                mv.setDataFlag("estimate");
                long equipmentCount = statsMapper.countEquipment();
                if (equipmentCount <= 0 || downHours == null)
                {
                    mv.setValue(null);
                    return mv;
                }
                BigDecimal totalHours = DAILY_RUN_HOURS
                        .multiply(BigDecimal.valueOf(equipmentCount))
                        .multiply(BigDecimal.valueOf(daysInMonth));
                if (totalHours.compareTo(BigDecimal.ZERO) <= 0)
                {
                    mv.setValue(null);
                    return mv;
                }
                // 可用率 =（计划运行工时 − 停机工时）/ 计划运行工时
                BigDecimal availability = totalHours.subtract(downHours)
                        .divide(totalHours, 4, RoundingMode.HALF_UP);
                // 质量因子 = 当月完工工单良品数 / 完工数（无完工工单时按 100% 计）
                BigDecimal quality = BigDecimal.ONE;
                BigDecimal finishedQty = statsMapper.sumFinishedQty(monthStart, nextMonthStart);
                if (finishedQty != null && finishedQty.compareTo(BigDecimal.ZERO) > 0)
                {
                    BigDecimal qualifiedQty = statsMapper.sumQualifiedQty(monthStart, nextMonthStart);
                    quality = qualifiedQty.divide(finishedQty, 4, RoundingMode.HALF_UP);
                }
                BigDecimal oee = availability.multiply(PERFORMANCE_FACTOR).multiply(quality)
                        .multiply(BigDecimal.valueOf(100))
                        .setScale(2, RoundingMode.HALF_UP);
                if (oee.compareTo(BigDecimal.ZERO) < 0)
                {
                    oee = BigDecimal.ZERO;
                }
                mv.setValue(oee);
                return mv;
            }
            default:
                return null;
        }
    }

    private int daysInMonth(Date date)
    {
        Calendar c = Calendar.getInstance();
        c.setTime(date);
        return c.getActualMaximum(Calendar.DAY_OF_MONTH);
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
