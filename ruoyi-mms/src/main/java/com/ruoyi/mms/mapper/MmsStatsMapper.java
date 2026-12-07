package com.ruoyi.mms.mapper;

import java.math.BigDecimal;
import java.util.Date;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 生产决策支持统计 Mapper（供 MmsStatsProvider 使用）
 *
 * 口径对应 bi_metric_dict：MMS_WO_RATE / MMS_EXCEPTION / DMS_OEE。
 *
 * @author ruoyi
 */
public interface MmsStatsMapper
{
    /**
     * 工单计数（MMS_WO_RATE，全量累计口径）：{finished: 已完工+已关闭, valid: 有效工单（扣除草稿/作废）}
     */
    Map<String, Object> selectWorkOrderCount();

    /**
     * 当月新增异常工单数（MMS_EXCEPTION）：report_time 落在 [monthStart, dayEnd)
     */
    Long selectAbnormalCount(@Param("monthStart") Date monthStart, @Param("dayEnd") Date dayEnd);

    /**
     * 当月设备综合效率（DMS_OEE，估算口径）：mms_oee_snapshot 当月 OEE 均值×100，
     * 快照日期落在 [monthStart, dayEnd)
     */
    BigDecimal selectOeeAvg(@Param("monthStart") Date monthStart, @Param("dayEnd") Date dayEnd);
}
