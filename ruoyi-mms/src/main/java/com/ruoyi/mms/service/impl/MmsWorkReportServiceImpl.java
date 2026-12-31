package com.ruoyi.mms.service.impl;

import com.ruoyi.common.annotation.DataScope;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mms.domain.MmsWorkOrder;
import com.ruoyi.mms.domain.MmsWorkReport;
import com.ruoyi.mms.mapper.MmsWorkOrderMapper;
import com.ruoyi.mms.mapper.MmsWorkReportMapper;
import com.ruoyi.mms.service.IMmsWorkReportService;
import com.ruoyi.system.utils.MessageHelper;
import java.math.BigDecimal;
import org.apache.ibatis.session.SqlSessionFactory;

/**
 * 报工 Service实现
 *
 * 报工状态机：
 * 0(待审核) → 1(已审核) / 2(已驳回)
 *
 * 审核通过时联动更新工单：
 * - 工单状态 → 执行中(2)
 * - 工单完工数量累计
 * - 工单合格数量累计
 * - 工单不良数量累计
 *
 * @author ruoyi
 */
@Service
public class MmsWorkReportServiceImpl implements IMmsWorkReportService
{
    @Autowired
    private MmsWorkReportMapper workReportMapper;

    @Autowired
    private MmsWorkOrderMapper workOrderMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private MessageHelper messageHelper;

    @Autowired
    private com.ruoyi.mms.service.IMmsGenealogySyncService genealogySyncService;

    @Autowired
    private SqlSessionFactory sqlSessionFactory;

    @Override
    @DataScope(deptAlias = "mms_work_report")
    public List<MmsWorkReport> selectWorkReportList(MmsWorkReport workReport)
    {
        return workReportMapper.selectWorkReportList(workReport);
    }

    @Override
    public MmsWorkReport selectWorkReportById(Long reportId)
    {
        return workReportMapper.selectWorkReportById(reportId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertWorkReport(MmsWorkReport workReport)
    {
        // 自动生成报工单号
        if (StringUtils.isEmpty(workReport.getReportNo()))
        {
            workReport.setReportNo(mkNumberRuleService.generateNumber("mms_work_report"));
        }
        // 默认状态为待审核
        if (StringUtils.isEmpty(workReport.getStatus()))
        {
            workReport.setStatus("0");
        }
        // 默认来源为手动报工
        if (StringUtils.isEmpty(workReport.getSource()))
        {
            workReport.setSource("1");
        }
        workReport.setDelFlag("0");
        workReport.setCreateBy(SecurityUtils.getUsername());
        workReport.setCreateTime(DateUtils.getNowDate());
        workReport.setReportBy(SecurityUtils.getUsername());
        workReport.setReportTime(new Date());
        // 校验工单状态：工单需为已下达(1)或执行中(2)
        if (workReport.getWorkOrderId() != null)
        {
            MmsWorkOrder wo = workOrderMapper.selectWorkOrderById(workReport.getWorkOrderId());
            if (wo != null)
            {
                if ("0".equals(wo.getStatus()))
                {
                    throw new ServiceException("工单[" + wo.getWorkOrderNo() + "]未下达，不允许报工");
                }
                if ("4".equals(wo.getStatus()) || "6".equals(wo.getStatus()))
                {
                    throw new ServiceException("工单[" + wo.getWorkOrderNo() + "]已关闭/作废，不允许报工");
                }
                if ("3".equals(wo.getStatus()))
                {
                    throw new ServiceException("工单[" + wo.getWorkOrderNo() + "]已完工，不允许报工");
                }
                if ("5".equals(wo.getStatus()))
                {
                    throw new ServiceException("工单[" + wo.getWorkOrderNo() + "]已暂停，请先恢复后再报工");
                }
            }
        }
        int rows = workReportMapper.insertWorkReport(workReport);

        // 发送消息：报工待审核
        if (workReport.getWorkOrderId() != null)
        {
            MmsWorkOrder wo = workOrderMapper.selectWorkOrderById(workReport.getWorkOrderId());
            if (wo != null)
            {
                String content = "报工数量：" + (workReport.getGoodQty() != null ? workReport.getGoodQty().toPlainString() : "0")
                        + (wo.getUnit() != null ? wo.getUnit() : "")
                        + "，请审核";
                messageHelper.sendMessage(
                    "工单" + wo.getWorkOrderNo() + "报工待审核",
                    content,
                    "3",   // 审批消息
                    "2",   // 重要
                    "mms",
                    workReport.getReportId(),
                    "/mms/workorder-group/dispatch?id=" + workReport.getReportId(),
                    "mms:report:audit",
                    "0",   // bizStatus: 待审核
                    "派工管理"  // bizEntryName
                );
            }
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateWorkReport(MmsWorkReport workReport)
    {
        // 已审核的报工不允许修改
        MmsWorkReport existing = workReportMapper.selectWorkReportById(workReport.getReportId());
        if (existing != null && "1".equals(existing.getStatus()))
        {
            throw new ServiceException("报工记录已审核，不允许修改");
        }
        return workReportMapper.updateWorkReport(workReport);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteWorkReportByIds(Long[] reportIds)
    {
        // 已审核的报工不允许删除
        for (Long id : reportIds)
        {
            MmsWorkReport report = workReportMapper.selectWorkReportById(id);
            if (report != null && "1".equals(report.getStatus()))
            {
                throw new ServiceException("报工记录[" + report.getReportNo() + "]已审核，不允许删除");
            }
        }
        int rows = workReportMapper.deleteWorkReportByIds(reportIds);
        // 报工记录删除后同步关闭关联消息提醒，避免消息中心残留"孤儿消息"
        for (Long id : reportIds)
        {
            messageHelper.markHandled("mms", id);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int auditWorkReport(Long reportId, String status, String auditRemark)
    {
        MmsWorkReport report = workReportMapper.selectWorkReportById(reportId);
        if (report == null)
        {
            throw new ServiceException("报工记录不存在或已删除");
        }
        // 状态校验：只有待审核(0)可审核
        if (!"0".equals(report.getStatus()))
        {
            throw new ServiceException("报工记录[" + report.getReportNo() + "]当前状态为" + statusName(report.getStatus()) + "，只有待审核状态可审核");
        }
        // status: "1"=通过, "2"=驳回
        if (!"1".equals(status) && !"2".equals(status))
        {
            throw new ServiceException("无效的审核状态值，1=通过，2=驳回");
        }

        report.setStatus(status);
        report.setAuditBy(SecurityUtils.getUsername());
        report.setAuditTime(new Date());
        report.setAuditRemark(auditRemark);
        int rows = workReportMapper.updateWorkReport(report);

        // ===== 谱系联动：报工审核通过 → 写入报工谱系（report，工序维度，幂等，失败不阻断） =====
        if ("1".equals(status))
        {
            genealogySyncService.syncReport(
                    report.getReportNo(), report.getWorkOrderNo(),
                    report.getProcessId(), report.getProcessName(),
                    report.getResourceName(), report.getTeamName(),
                    report.getGoodQty(), report.getReportBy(), report.getReportTime());
        }

        // 审核通过时联动更新工单进度
        if ("1".equals(status) && report.getWorkOrderId() != null)
        {
            MmsWorkOrder wo = workOrderMapper.selectWorkOrderById(report.getWorkOrderId());
            if (wo != null)
            {
                // 累计完工数量
                BigDecimal finishedQty = wo.getFinishedQty() == null ? BigDecimal.ZERO : wo.getFinishedQty();
                BigDecimal qualifiedQty = wo.getQualifiedQty() == null ? BigDecimal.ZERO : wo.getQualifiedQty();
                BigDecimal defectQty = wo.getDefectQty() == null ? BigDecimal.ZERO : wo.getDefectQty();

                BigDecimal addGood = report.getGoodQty() == null ? BigDecimal.ZERO : report.getGoodQty();
                BigDecimal addDefect = report.getDefectQty() == null ? BigDecimal.ZERO : report.getDefectQty();

                wo.setFinishedQty(finishedQty.add(addGood).add(addDefect));
                wo.setQualifiedQty(qualifiedQty.add(addGood));
                wo.setDefectQty(defectQty.add(addDefect));

                // 工单状态联动：已下达(1) → 执行中(2)
                // 报工只是执行中的动作，不再单独设状态
                if ("1".equals(wo.getStatus()))
                {
                    wo.setStatus("2");
                    wo.setActualStart(new Date());
                }

                wo.setUpdateBy(SecurityUtils.getUsername());
                workOrderMapper.updateWorkOrder(wo);

                // ===== 计划排程（APS）进度回传：来源编号为 AP 开头工单时，报工审核通过后
                // 按 OpenApsController 约定回传进度（JDBC 直写同库 aps 表，零模块耦合，失败不阻断报工审核）=====
                if (wo.getSourceNo() != null && wo.getSourceNo().startsWith("AP"))
                {
                    syncProgressToAps(wo, report);
                }
            }
        }

        return rows;
    }

    /**
     * MMS 报工审核通过 → APS 进度回传（零模块耦合：同库 JDBC 直写 aps_wo_progress / aps_work_order / aps_change_log）
     * 幂等性说明：每次审核通过产生一次回传（与 mms 报工审核 1:1），APS 侧按累计数量更新
     */
    private void syncProgressToAps(MmsWorkOrder wo, MmsWorkReport report)
    {
        String insertProgressSql = "INSERT INTO aps_wo_progress (wo_id, wo_no, process_name, report_qty, defect_qty, report_by, report_time, source, create_by, create_time, remark) "
                + "SELECT a.wo_id, a.wo_no, ?, ?, ?, ?, sysdate(), 'openapi', ?, sysdate(), ? FROM aps_work_order a WHERE a.mms_wo_id = ? AND a.del_flag='0' LIMIT 1";
        String updateWoSql = "UPDATE aps_work_order a "
                + "SET a.finish_qty = LEAST(a.plan_qty, a.finish_qty + ?), "
                + "a.defect_qty = a.defect_qty + ?, "
                + "a.actual_start = IFNULL(a.actual_start, sysdate()), "
                + "a.wo_status = CASE WHEN a.finish_qty + ? >= a.plan_qty THEN '2' WHEN a.wo_status IN ('0','3','4') THEN a.wo_status ELSE '1' END, "
                + "a.update_by = ?, a.update_time = sysdate() "
                + "WHERE a.mms_wo_id = ? AND a.del_flag='0' AND a.wo_status NOT IN ('3','4')";
        String updatePlanSql = "UPDATE aps_plan p JOIN aps_work_order a ON a.plan_id = p.plan_id "
                + "SET p.plan_status = CASE WHEN a.finish_qty + ? >= a.plan_qty THEN '3' ELSE '2' END, p.update_by = ?, p.update_time = sysdate() "
                + "WHERE a.mms_wo_id = ? AND a.del_flag='0' AND p.plan_status NOT IN ('3')";
        String insertChangeSql = "INSERT INTO aps_change_log (biz_type, biz_id, biz_no, change_type, change_before, change_after, change_reason, create_by, create_time) "
                + "SELECT '2', a.wo_id, a.wo_no, '2', CONCAT('累计完成 ', a.finish_qty - ?), CONCAT('累计完成 ', a.finish_qty), ?, ?, sysdate() "
                + "FROM aps_work_order a WHERE a.mms_wo_id = ? AND a.del_flag='0' LIMIT 1";
        BigDecimal good = report.getGoodQty() == null ? BigDecimal.ZERO : report.getGoodQty();
        BigDecimal defect = report.getDefectQty() == null ? BigDecimal.ZERO : report.getDefectQty();
        String operator = SecurityUtils.getUsername();
        String reason = (report.getProcessName() != null ? report.getProcessName() : "生产报工") + " 报工 " + good + "（MMS " + wo.getWorkOrderNo() + "）";
        try (org.apache.ibatis.session.SqlSession sqlSession = sqlSessionFactory.openSession(true))
        {
            java.sql.Connection conn = sqlSession.getConnection();
            try (java.sql.PreparedStatement ps = conn.prepareStatement(insertProgressSql))
            {
                ps.setString(1, report.getProcessName());
                ps.setBigDecimal(2, good);
                ps.setBigDecimal(3, defect);
                ps.setString(4, operator);
                ps.setString(5, operator);
                ps.setString(6, "MMS报工回传：" + report.getReportNo());
                ps.setLong(7, wo.getWorkOrderId());
                ps.executeUpdate();
            }
            try (java.sql.PreparedStatement ps = conn.prepareStatement(updateWoSql))
            {
                ps.setBigDecimal(1, good);
                ps.setBigDecimal(2, defect);
                ps.setBigDecimal(3, good.add(defect));
                ps.setString(4, operator);
                ps.setLong(5, wo.getWorkOrderId());
                ps.executeUpdate();
            }
            try (java.sql.PreparedStatement ps = conn.prepareStatement(updatePlanSql))
            {
                ps.setBigDecimal(1, good.add(defect));
                ps.setString(2, operator);
                ps.setLong(3, wo.getWorkOrderId());
                ps.executeUpdate();
            }
            try (java.sql.PreparedStatement ps = conn.prepareStatement(insertChangeSql))
            {
                ps.setBigDecimal(1, good);
                ps.setString(2, reason);
                ps.setString(3, operator);
                ps.setLong(4, wo.getWorkOrderId());
                ps.executeUpdate();
            }
        }
        catch (Exception e)
        {
            // 回传失败不阻断 MMS 报工审核，留错误日志便于排查
            org.slf4j.LoggerFactory.getLogger(MmsWorkReportServiceImpl.class)
                    .error("APS进度回传失败（mms工单{}）：{}", wo.getWorkOrderNo(), e.getMessage());
        }
    }

    // ========== 私有辅助方法 ==========

    private String statusName(String status)
    {
        switch (status)
        {
            case "0": return "待审核";
            case "1": return "已审核";
            case "2": return "已驳回";
            default: return "未知(" + status + ")";
        }
    }

}
