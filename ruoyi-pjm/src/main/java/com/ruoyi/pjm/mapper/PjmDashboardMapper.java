package com.ruoyi.pjm.mapper;

import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 项目管理统计分析 Mapper（工作台 / 项目看板只读聚合）
 *
 * 说明：
 * 1. 项目已关闭 MyBatis 驼峰自动映射，这里全部显式写列别名；
 * 2. 口径与项目列表页保持一致（del_flag = '0'）；
 * 3. 在管项目 = 通过(2) / 执行中(3) / 暂停(6)，草稿、待审、已完成、已关闭、驳回不计入。
 *
 * @author ruoyi
 */
public interface PjmDashboardMapper
{
    /** 项目总量 + 合同/预算/回款金额汇总 */
    @Select("SELECT COUNT(*) AS total, "
            + "IFNULL(SUM(contract_amount), 0) AS contractAmount, "
            + "IFNULL(SUM(budget_amount), 0) AS budgetAmount, "
            + "IFNULL(SUM(received_amount), 0) AS receivedAmount, "
            + "IFNULL(SUM(paid_amount), 0) AS paidAmount "
            + "FROM pjm_project WHERE del_flag = '0'")
    Map<String, Object> selectProjectTotals();

    /** 项目状态分布（0草稿 1待审 2通过 3执行 4完成 5关闭 6暂停 7驳回） */
    @Select("SELECT status AS status, COUNT(*) AS cnt, IFNULL(SUM(contract_amount), 0) AS amount "
            + "FROM pjm_project WHERE del_flag = '0' GROUP BY status")
    List<Map<String, Object>> selectProjectStatusStats();

    /** 逾期项目：在管且计划结束日已过 */
    @Select("SELECT COUNT(*) AS cnt FROM pjm_project "
            + "WHERE del_flag = '0' AND status IN ('2', '3', '6') "
            + "AND end_date IS NOT NULL AND end_date < CURDATE()")
    Map<String, Object> selectProjectOverdue();

    /** 近 6 个月立项趋势（按创建月份） */
    @Select("SELECT DATE_FORMAT(create_time, '%Y-%m') AS ym, COUNT(*) AS cnt, "
            + "IFNULL(SUM(contract_amount), 0) AS amount "
            + "FROM pjm_project WHERE del_flag = '0' "
            + "AND create_time >= DATE_SUB(DATE_FORMAT(CURDATE(), '%Y-%m-01'), INTERVAL 5 MONTH) "
            + "GROUP BY DATE_FORMAT(create_time, '%Y-%m') ORDER BY ym")
    List<Map<String, Object>> selectProjectMonthlyTrend();

    /** WBS 任务统计（0未开始 1进行中 2完成 3取消 4延期） */
    @Select("SELECT COUNT(*) AS total, "
            + "IFNULL(SUM(CASE WHEN status = '1' THEN 1 ELSE 0 END), 0) AS runningCnt, "
            + "IFNULL(SUM(CASE WHEN status = '2' THEN 1 ELSE 0 END), 0) AS doneCnt, "
            + "IFNULL(SUM(CASE WHEN status = '0' THEN 1 ELSE 0 END), 0) AS notStartedCnt, "
            + "IFNULL(SUM(CASE WHEN status = '4' THEN 1 ELSE 0 END), 0) AS delayedCnt "
            + "FROM pjm_wbs_task WHERE del_flag = '0'")
    Map<String, Object> selectTaskStats();

    /** 风险/问题统计（0开放 1处理中 2已解决 3已关闭；等级 3高 4紧急） */
    @Select("SELECT COUNT(*) AS total, "
            + "IFNULL(SUM(CASE WHEN status IN ('0', '1') THEN 1 ELSE 0 END), 0) AS openCnt, "
            + "IFNULL(SUM(CASE WHEN status IN ('0', '1') AND level IN ('3', '4') THEN 1 ELSE 0 END), 0) AS highOpenCnt "
            + "FROM pjm_risk WHERE del_flag = '0'")
    Map<String, Object> selectRiskStats();

    /** 里程碑统计（0未达成 1已达成 2已延期） */
    @Select("SELECT COUNT(*) AS total, "
            + "IFNULL(SUM(CASE WHEN status = '1' THEN 1 ELSE 0 END), 0) AS reachedCnt, "
            + "IFNULL(SUM(CASE WHEN status = '2' THEN 1 ELSE 0 END), 0) AS delayedCnt, "
            + "IFNULL(SUM(CASE WHEN status = '0' THEN 1 ELSE 0 END), 0) AS pendingCnt "
            + "FROM pjm_milestone WHERE del_flag = '0'")
    Map<String, Object> selectMilestoneStats();

    /** 质保金即将到期/已到期且未收完的项目数（工作台待办） */
    @Select("SELECT COUNT(*) FROM pjm_project p "
            + "WHERE p.del_flag = '0' AND IFNULL(p.warranty_amount, 0) > 0 AND p.warranty_end_date IS NOT NULL "
            + "AND p.warranty_end_date <= DATE_ADD(CURDATE(), INTERVAL 30 DAY) "
            + "AND p.warranty_amount > IFNULL((SELECT SUM(pm.amount) FROM pjm_payment pm "
            + "WHERE pm.project_id = p.project_id AND pm.del_flag = '0' AND pm.receipt_type = '2'), 0)")
    int selectWarrantyDueCount();

    /** 质保金到期提醒扫描列表（提前 days 天，含已到期未收回） */
    @Select("SELECT p.project_id AS projectId, p.project_no AS projectNo, p.project_name AS projectName, "
            + "p.warranty_amount AS warrantyAmount, p.warranty_end_date AS warrantyEndDate, "
            + "IFNULL((SELECT SUM(pm.amount) FROM pjm_payment pm "
            + "WHERE pm.project_id = p.project_id AND pm.del_flag = '0' AND pm.receipt_type = '2'), 0) AS warrantyReceivedAmount "
            + "FROM pjm_project p "
            + "WHERE p.del_flag = '0' AND IFNULL(p.warranty_amount, 0) > 0 AND p.warranty_end_date IS NOT NULL "
            + "AND p.warranty_end_date <= DATE_ADD(CURDATE(), INTERVAL #{days} DAY) "
            + "AND p.warranty_amount > IFNULL((SELECT SUM(pm.amount) FROM pjm_payment pm "
            + "WHERE pm.project_id = p.project_id AND pm.del_flag = '0' AND pm.receipt_type = '2'), 0)")
    List<Map<String, Object>> selectWarrantyReminderList(@Param("days") int days);

    /** 该项目是否已有未处理的质保金提醒消息（同项目去重） */
    @Select("SELECT COUNT(*) FROM sys_message "
            + "WHERE biz_source = 'pjm' AND biz_id = #{projectId} AND biz_handled = '0' "
            + "AND message_title LIKE '【质保金】%'")
    int countOpenWarrantyRemind(@Param("projectId") Long projectId);
}
