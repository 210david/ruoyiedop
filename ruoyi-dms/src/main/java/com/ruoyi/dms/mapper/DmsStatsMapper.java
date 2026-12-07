package com.ruoyi.dms.mapper;

import java.math.BigDecimal;
import java.util.Date;
import org.apache.ibatis.annotations.Param;

/**
 * 设备决策支持统计 Mapper（供 DmsStatsProvider 使用）
 *
 * @author ruoyi
 */
public interface DmsStatsMapper
{
    /**
     * 当月故障停机时长合计（DMS_DOWN_HRS）：故障报修工单（order_type=0），
     * 报修时间落在 [monthStart, dayEnd) 区间的停机时长求和
     */
    BigDecimal selectDownHours(@Param("monthStart") Date monthStart, @Param("dayEnd") Date dayEnd);
}
