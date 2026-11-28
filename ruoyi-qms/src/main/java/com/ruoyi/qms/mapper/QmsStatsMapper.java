package com.ruoyi.qms.mapper;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Select;

/**
 * 决策支持 BI 指标统计 Mapper（质量域）
 *
 * 指标口径（bi_metric_dict.caliber_desc）：累积类与时点类均无日期过滤
 * - QMS_PASS_RATE 全量累计：一次检验合格 / 已判定检验（task_status=2 已判定，inspect_result 1=合格）
 * - QMS_NCR_OPEN  时点存量：当前状态不等于已关闭的 NCR 数（ncr_status 4=已关闭 5=已作废 视为关闭）
 * - QMS_CAPA_RATE 全量累计：已关闭 CAPA / CAPA 总数（capa_status 3=已关闭）
 *
 * @author ruoyi
 */
@Mapper
public interface QmsStatsMapper
{
    @Select("SELECT COUNT(*) FROM qms_insp_task WHERE del_flag = '0' AND task_status = '2'")
    long countJudged();

    @Select("SELECT COUNT(*) FROM qms_insp_task WHERE del_flag = '0' " +
            "AND task_status = '2' AND inspect_result = '1'")
    long countPass();

    @Select("SELECT COUNT(*) FROM qms_ncr WHERE del_flag = '0' AND ncr_status NOT IN ('4', '5')")
    long countNcrOpen();

    @Select("SELECT COUNT(*) FROM qms_capa WHERE del_flag = '0'")
    long countCapa();

    @Select("SELECT COUNT(*) FROM qms_capa WHERE del_flag = '0' AND capa_status = '3'")
    long countCapaClosed();
}
