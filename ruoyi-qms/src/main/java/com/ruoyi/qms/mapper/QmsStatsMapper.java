package com.ruoyi.qms.mapper;

import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 质量决策支持统计 Mapper（供 QmsStatsProvider 使用）
 *
 * 口径对应 bi_metric_dict：QMS_PASS_RATE / QMS_NCR_OPEN / QMS_CAPA_RATE，
 * 其中 passRate / capaCloseRate 与 QMS 看板（QmsDashboardController）口径一致。
 *
 * @author ruoyi
 */
public interface QmsStatsMapper
{
    /**
     * 检验任务计数（QMS_PASS_RATE）：{pass: 已完成且合格, completed: 已完成}
     */
    Map<String, Object> selectInspCount();

    /**
     * 未关闭 NCR 数（QMS_NCR_OPEN）：状态≠已关闭（4）
     */
    Long selectNcrOpenCount();

    /**
     * CAPA 计数（QMS_CAPA_RATE）：{closed: 已关闭(3), total: 全部}
     */
    Map<String, Object> selectCapaCount();
}
