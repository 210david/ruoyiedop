package com.ruoyi.pjm.controller;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.pjm.mapper.PjmDashboardMapper;

/**
 * 项目管理统计分析 Controller（工作台顶部项目统计卡片 + 图表）
 *
 * 数据全部来自项目管理模块自身的只读聚合，不跨模块取数，
 * 供工作台以「卡片 + 图表」形式展示项目立项、任务、风险与里程碑的全局统计。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/pjm/dashboard")
public class PjmDashboardController extends BaseController
{
    /** pjm_project.status 字典 */
    private static final String[][] STATUS_META = {
            { "0", "草稿", "#94a3b8" },
            { "1", "待审批", "#2563eb" },
            { "2", "审批通过", "#0ea5e9" },
            { "3", "执行中", "#0d9488" },
            { "4", "已完成", "#12a65c" },
            { "5", "已关闭", "#64748b" },
            { "6", "暂停", "#e8900f" },
            { "7", "驳回", "#e9423a" }
    };

    @Autowired
    private PjmDashboardMapper dashboardMapper;

    /**
     * 项目管理统计概览（工作台顶部区域）
     */
    @GetMapping("/overview")
    public AjaxResult overview()
    {
        Map<String, Object> result = new LinkedHashMap<>();

        Map<String, Object> totals = dashboardMapper.selectProjectTotals();
        int projectTotal = intOf(totals.get("total"));

        // 状态分布（补齐字典中未出现的状态，保证图表完整）
        List<Map<String, Object>> statusRows = dashboardMapper.selectProjectStatusStats();
        Map<String, Map<String, Object>> statusMap = new HashMap<>();
        if (statusRows != null)
        {
            for (Map<String, Object> row : statusRows)
            {
                statusMap.put(text(row.get("status")), row);
            }
        }
        List<Map<String, Object>> statusDistribution = new ArrayList<>();
        for (String[] meta : STATUS_META)
        {
            Map<String, Object> row = statusMap.get(meta[0]);
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("status", meta[0]);
            item.put("name", meta[1]);
            item.put("color", meta[2]);
            item.put("count", row == null ? 0 : intOf(row.get("cnt")));
            item.put("amount", row == null ? BigDecimal.ZERO : decOf(row.get("amount")));
            statusDistribution.add(item);
        }

        int draft = countOf(statusDistribution, "0");
        int pending = countOf(statusDistribution, "1");
        int approved = countOf(statusDistribution, "2");
        int executing = countOf(statusDistribution, "3");
        int completed = countOf(statusDistribution, "4");
        int closed = countOf(statusDistribution, "5");
        int paused = countOf(statusDistribution, "6");
        int rejected = countOf(statusDistribution, "7");
        int running = approved + executing + paused;
        int overdue = intOf(dashboardMapper.selectProjectOverdue().get("cnt"));

        result.put("projectTotal", projectTotal);
        result.put("draftProjects", draft);
        result.put("pendingProjects", pending);
        result.put("approvedProjects", approved);
        result.put("executingProjects", executing);
        result.put("pausedProjects", paused);
        result.put("completedProjects", completed);
        result.put("closedProjects", closed);
        result.put("rejectedProjects", rejected);
        result.put("runningProjects", running);
        result.put("overdueProjects", overdue);
        result.put("completionRate", projectTotal > 0
                ? BigDecimal.valueOf(completed * 100.0 / projectTotal).setScale(1, RoundingMode.HALF_UP) : BigDecimal.ZERO);
        result.put("contractAmount", decOf(totals.get("contractAmount")));
        result.put("budgetAmount", decOf(totals.get("budgetAmount")));
        result.put("receivedAmount", decOf(totals.get("receivedAmount")));
        result.put("paidAmount", decOf(totals.get("paidAmount")));

        // WBS 任务 / 风险 / 里程碑
        Map<String, Object> task = dashboardMapper.selectTaskStats();
        int taskTotal = intOf(task.get("total"));
        int taskDone = intOf(task.get("doneCnt"));
        result.put("taskTotal", taskTotal);
        result.put("taskRunning", intOf(task.get("runningCnt")));
        result.put("taskDone", taskDone);
        result.put("taskNotStarted", intOf(task.get("notStartedCnt")));
        result.put("taskDelayed", intOf(task.get("delayedCnt")));
        result.put("taskCompletionRate", taskTotal > 0
                ? BigDecimal.valueOf(taskDone * 100.0 / taskTotal).setScale(1, RoundingMode.HALF_UP) : BigDecimal.ZERO);

        Map<String, Object> risk = dashboardMapper.selectRiskStats();
        result.put("riskTotal", intOf(risk.get("total")));
        result.put("riskOpen", intOf(risk.get("openCnt")));
        result.put("riskHighOpen", intOf(risk.get("highOpenCnt")));

        Map<String, Object> milestone = dashboardMapper.selectMilestoneStats();
        int milestoneTotal = intOf(milestone.get("total"));
        int milestoneReached = intOf(milestone.get("reachedCnt"));
        result.put("milestoneTotal", milestoneTotal);
        result.put("milestoneReached", milestoneReached);
        result.put("milestoneDelayed", intOf(milestone.get("delayedCnt")));
        result.put("milestonePending", intOf(milestone.get("pendingCnt")));
        result.put("milestoneReachRate", milestoneTotal > 0
                ? BigDecimal.valueOf(milestoneReached * 100.0 / milestoneTotal).setScale(1, RoundingMode.HALF_UP) : BigDecimal.ZERO);

        // 近 6 个月立项趋势（补零月份，保证折线连续）
        result.put("statusDistribution", statusDistribution);
        result.put("monthlyTrend", buildMonthlyTrend());
        return AjaxResult.success(result);
    }

    /** 近 6 个月立项数量与合同金额（缺失月份补 0） */
    private List<Map<String, Object>> buildMonthlyTrend()
    {
        Map<String, Map<String, Object>> trendMap = new HashMap<>();
        List<Map<String, Object>> rows = dashboardMapper.selectProjectMonthlyTrend();
        if (rows != null)
        {
            for (Map<String, Object> row : rows)
            {
                trendMap.put(text(row.get("ym")), row);
            }
        }

        DateTimeFormatter formatter = DateTimeFormatter.ofPattern("yyyy-MM");
        LocalDate today = LocalDate.now();
        List<Map<String, Object>> trend = new ArrayList<>();
        for (int i = 5; i >= 0; i--)
        {
            String month = today.minusMonths(i).format(formatter);
            Map<String, Object> row = trendMap.get(month);
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("month", month);
            item.put("count", row == null ? 0 : intOf(row.get("cnt")));
            item.put("amount", row == null ? BigDecimal.ZERO : decOf(row.get("amount")));
            trend.add(item);
        }
        return trend;
    }

    private int countOf(List<Map<String, Object>> distribution, String status)
    {
        for (Map<String, Object> item : distribution)
        {
            if (status.equals(item.get("status")))
            {
                return intOf(item.get("count"));
            }
        }
        return 0;
    }

    private String text(Object value)
    {
        return value == null ? "" : String.valueOf(value);
    }

    private int intOf(Object value)
    {
        if (value == null)
        {
            return 0;
        }
        if (value instanceof Number)
        {
            return ((Number) value).intValue();
        }
        try
        {
            return new BigDecimal(String.valueOf(value)).intValue();
        }
        catch (Exception e)
        {
            return 0;
        }
    }

    private BigDecimal decOf(Object value)
    {
        if (value == null)
        {
            return BigDecimal.ZERO;
        }
        if (value instanceof BigDecimal)
        {
            return (BigDecimal) value;
        }
        try
        {
            return new BigDecimal(String.valueOf(value));
        }
        catch (Exception e)
        {
            return BigDecimal.ZERO;
        }
    }
}
