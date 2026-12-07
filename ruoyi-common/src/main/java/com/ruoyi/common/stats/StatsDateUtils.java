package com.ruoyi.common.stats;

import java.util.Calendar;
import java.util.Date;

/**
 * 统计指标日期工具（决策支持模块各 StatsProvider 共用）
 *
 * 快照约定：metricDate 一律截断到当日零点；月频指标以 metricDate 所属月份聚合，
 * 月初~metricDate 为累计窗口（当月至今口径，回补历史快照时同样成立）。
 *
 * @author ruoyi
 */
public class StatsDateUtils
{
    private StatsDateUtils()
    {
    }

    /** 截断到当日零点 */
    public static Date dayStart(Date date)
    {
        Calendar cal = Calendar.getInstance();
        cal.setTime(date);
        cal.set(Calendar.HOUR_OF_DAY, 0);
        cal.set(Calendar.MINUTE, 0);
        cal.set(Calendar.SECOND, 0);
        cal.set(Calendar.MILLISECOND, 0);
        return cal.getTime();
    }

    /** 次日零点（统计区间上界，左闭右开） */
    public static Date nextDayStart(Date date)
    {
        Calendar cal = Calendar.getInstance();
        cal.setTime(dayStart(date));
        cal.add(Calendar.DAY_OF_MONTH, 1);
        return cal.getTime();
    }

    /** metricDate 所属月份的 1 日零点 */
    public static Date monthStart(Date date)
    {
        Calendar cal = Calendar.getInstance();
        cal.setTime(dayStart(date));
        cal.set(Calendar.DAY_OF_MONTH, 1);
        return cal.getTime();
    }

    /** 指标值比率换算：比值 × 100，保留 2 位小数（分母为 0 返回 null，不充当无数据） */
    public static java.math.BigDecimal toPercent(long numerator, long denominator)
    {
        if (denominator <= 0)
        {
            return null;
        }
        return java.math.BigDecimal.valueOf(numerator * 100.0 / denominator)
                .setScale(2, java.math.RoundingMode.HALF_UP);
    }
}
