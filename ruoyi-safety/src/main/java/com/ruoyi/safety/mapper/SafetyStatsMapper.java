package com.ruoyi.safety.mapper;

import java.util.Map;

/**
 * 安全决策支持统计 Mapper（供 SafetyStatsProvider 使用）
 *
 * @author ruoyi
 */
public interface SafetyStatsMapper
{
    /**
     * 隐患计数（SAFETY_RECT_RATE）：{rectified: 已闭环(6), total: 累计（扣除草稿）}
     */
    Map<String, Object> selectHazardCount();
}
