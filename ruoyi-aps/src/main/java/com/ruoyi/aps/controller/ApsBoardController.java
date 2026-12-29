package com.ruoyi.aps.controller;

import java.util.List;
import java.util.Map;
import java.math.BigDecimal;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.aps.domain.ApsDemand;
import com.ruoyi.aps.domain.ApsPlan;
import com.ruoyi.aps.domain.ApsWorkOrder;
import com.ruoyi.aps.service.IApsDemandService;
import com.ruoyi.aps.service.IApsPlanService;
import com.ruoyi.aps.service.IApsWorkOrderService;

/**
 * 计划排程看板 Controller
 *
 * 订单/工单/需求三级进度统计，供生产进度看板页面与管理层只读查看。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/aps/board")
public class ApsBoardController extends BaseController
{
    @Autowired
    private IApsDemandService demandService;

    @Autowired
    private IApsPlanService planService;

    @Autowired
    private IApsWorkOrderService woService;

    /**
     * 看板总览：需求/计划/工单统计与状态计数
     */
    @PreAuthorize("@ss.hasPermi('aps:board:list')")
    @GetMapping("/overview")
    public AjaxResult overview()
    {
        // 需求统计
        ApsDemand dq = new ApsDemand();
        dq.setDemandStatus("0");
        List<ApsDemand> pendingDemands = demandService.selectDemandList(dq);
        // 计划进度汇总
        List<Map<String, Object>> planSummary = planService.selectPlanProgressSummary(new ApsPlan());
        // 工单状态计数
        List<ApsWorkOrder> wos = woService.selectWoList(new ApsWorkOrder());
        java.util.Map<String, Integer> woStatusCount = new java.util.HashMap<>();
        int woTotal = 0;
        BigDecimal woPlanQty = java.math.BigDecimal.ZERO;
        BigDecimal woFinishQty = java.math.BigDecimal.ZERO;
        java.util.Date today = new java.util.Date();
        int overdue = 0;
        for (ApsWorkOrder wo : wos)
        {
            woTotal++;
            woStatusCount.merge(wo.getWoStatus(), 1, Integer::sum);
            if (wo.getPlanQty() != null)
            {
                woPlanQty = woPlanQty.add(wo.getPlanQty());
            }
            if (wo.getFinishQty() != null)
            {
                woFinishQty = woFinishQty.add(wo.getFinishQty());
            }
            // 逾期未完工：执行中且计划完工日期早于今天
            if ("1".equals(wo.getWoStatus()) && wo.getPlanFinish() != null && wo.getPlanFinish().before(today))
            {
                overdue++;
            }
        }
        java.util.Map<String, Object> result = new java.util.HashMap<>();
        result.put("pendingDemandCount", pendingDemands == null ? 0 : pendingDemands.size());
        result.put("woTotal", woTotal);
        result.put("woStatusCount", woStatusCount);
        result.put("woPlanQty", woPlanQty);
        result.put("woFinishQty", woFinishQty);
        result.put("woOverdue", overdue);
        result.put("planSummary", planSummary == null ? new java.util.ArrayList<>() : planSummary.subList(0, Math.min(planSummary.size(), 200)));
        return success(result);
    }

    /**
     * 计划进度列表（订单/计划维度，含完成率）
     */
    @PreAuthorize("@ss.hasPermi('aps:board:list')")
    @GetMapping("/planProgress")
    public AjaxResult planProgress(ApsPlan plan)
    {
        return success(planService.selectPlanProgressSummary(plan));
    }

    /**
     * 工单状态计数（看板页签）
     */
    @PreAuthorize("@ss.hasPermi('aps:board:list')")
    @GetMapping("/statusCount")
    public AjaxResult statusCount()
    {
        return success(woService.selectWoList(new ApsWorkOrder()));
    }
}
