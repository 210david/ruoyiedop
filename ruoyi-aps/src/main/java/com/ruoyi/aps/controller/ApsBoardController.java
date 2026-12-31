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

    @Autowired
    private com.ruoyi.aps.service.IApsWoMaterialService woMaterialService;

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

    /**
     * 可视化大屏聚合：漏斗（需求→计划→工单→完成）、计划时间轴、逾期预警、产品完成率
     * 一次请求返回全部图表数据，避免多次往返
     */
    @PreAuthorize("@ss.hasPermi('aps:board:list')")
    @GetMapping("/chartData")
    public AjaxResult chartData()
    {
        java.util.Map<String, Object> result = new java.util.HashMap<>();

        // ===== 1. 漏斗：待排产需求 → 已下发计划 → 生产工单 → 已完工 =====
        ApsDemand demandQuery = new ApsDemand();
        List<ApsDemand> allDemands = demandService.selectDemandList(demandQuery);
        BigDecimal demandQty = BigDecimal.ZERO;
        int demandCount = 0;
        for (ApsDemand d : allDemands)
        {
            demandCount++;
            demandQty = demandQty.add(d.getDemandQty() == null ? BigDecimal.ZERO : d.getDemandQty());
        }
        List<Map<String, Object>> planSummary = planService.selectPlanProgressSummary(new ApsPlan());
        BigDecimal planQty = BigDecimal.ZERO;
        BigDecimal planFinishQty = BigDecimal.ZERO;
        for (Map<String, Object> p : planSummary)
        {
            planQty = planQty.add(toBigDecimal(p.get("plan_qty")));
            planFinishQty = planFinishQty.add(toBigDecimal(p.get("finishQty")));
        }
        List<ApsWorkOrder> wos = woService.selectWoList(new ApsWorkOrder());
        java.util.Map<String, Integer> woStatusCount = new java.util.LinkedHashMap<>();
        BigDecimal woQty = BigDecimal.ZERO;
        BigDecimal woFinish = BigDecimal.ZERO;
        java.util.List<java.util.Map<String, Object>> gantt = new java.util.ArrayList<>();
        java.util.List<java.util.Map<String, Object>> alarms = new java.util.ArrayList<>();
        java.util.Map<String, BigDecimal[]> productProgress = new java.util.LinkedHashMap<>();
        java.util.Date today = new java.util.Date();
        for (ApsWorkOrder wo : wos)
        {
            woStatusCount.merge(wo.getWoStatus() == null ? "0" : wo.getWoStatus(), 1, Integer::sum);
            BigDecimal pq = wo.getPlanQty() == null ? BigDecimal.ZERO : wo.getPlanQty();
            BigDecimal fq = wo.getFinishQty() == null ? BigDecimal.ZERO : wo.getFinishQty();
            woQty = woQty.add(pq);
            woFinish = woFinish.add(fq);

            // ===== 2. 计划时间轴（甘特）：工单条 + 状态着色 =====
            if (wo.getPlanStart() != null && wo.getPlanFinish() != null)
            {
                java.util.Map<String, Object> bar = new java.util.HashMap<>();
                bar.put("name", wo.getWoNo());
                bar.put("product", wo.getProductName());
                bar.put("planNo", wo.getPlanNo());
                bar.put("start", new java.text.SimpleDateFormat("yyyy-MM-dd").format(wo.getPlanStart()));
                bar.put("end", new java.text.SimpleDateFormat("yyyy-MM-dd").format(wo.getPlanFinish()));
                bar.put("status", wo.getWoStatus());
                bar.put("rate", pq.signum() > 0 ? fq.multiply(BigDecimal.valueOf(100)).divide(pq, 1, BigDecimal.ROUND_HALF_UP) : BigDecimal.ZERO);
                boolean overdueBar = !"2".equals(wo.getWoStatus()) && wo.getPlanFinish().before(today);
                bar.put("overdue", overdueBar);
                gantt.add(bar);
                // ===== 3. 逾期预警：未完工且计划完工 < 今天 =====
                if (overdueBar)
                {
                    java.util.Map<String, Object> alarm = new java.util.HashMap<>();
                    alarm.put("level", "danger");
                    alarm.put("title", "工单逾期未完：" + wo.getWoNo() + "（" + wo.getProductName() + "）");
                    alarm.put("detail", "计划完工 " + bar.get("end") + "，已完成 " + fq.stripTrailingZeros().toPlainString() + "/" + pq.stripTrailingZeros().toPlainString());
                    alarms.add(alarm);
                }
            }
            // 产品维度完成率
            if (wo.getProductName() != null)
            {
                BigDecimal[] acc = productProgress.computeIfAbsent(wo.getProductName(), k -> new BigDecimal[]{BigDecimal.ZERO, BigDecimal.ZERO});
                acc[0] = acc[0].add(pq);
                acc[1] = acc[1].add(fq);
            }
        }
        // 物料缺口预警（已展开未领齐的物料需求）
        try
        {
            List<com.ruoyi.aps.domain.ApsWoMaterial> gaps = woMaterialService.selectMaterialList(new com.ruoyi.aps.domain.ApsWoMaterial());
            int gapCount = 0;
            for (com.ruoyi.aps.domain.ApsWoMaterial m : gaps)
            {
                if ("0".equals(m.getRequireStatus()) && gapCount < 5)
                {
                    java.util.Map<String, Object> alarm = new java.util.HashMap<>();
                    alarm.put("level", "warning");
                    alarm.put("title", "物料待领料：" + m.getMaterialName());
                    alarm.put("detail", "工单 " + m.getWoNo() + "，需求 " + m.getRequireQty() + "，已领 " + m.getIssuedQty());
                    alarms.add(alarm);
                }
                if ("0".equals(m.getRequireStatus()))
                {
                    gapCount++;
                }
            }
        }
        catch (Exception ignore)
        {
            // 物料缺口统计失败不影响主看板
        }

        java.util.List<java.util.Map<String, Object>> funnel = new java.util.ArrayList<>();
        funnel.add(stage("待排产需求", demandCount, demandQty));
        funnel.add(stage("已下发计划", planSummary.size(), planQty));
        funnel.add(stage("生产工单", wos.size(), woQty));
        funnel.add(stage("累计完成", null, woFinish));

        // 产品完成率 Top5
        java.util.List<java.util.Map<String, Object>> productRates = new java.util.ArrayList<>();
        for (java.util.Map.Entry<String, BigDecimal[]> e : productProgress.entrySet())
        {
            java.util.Map<String, Object> row = new java.util.HashMap<>();
            row.put("product", e.getKey());
            row.put("planQty", e.getValue()[0]);
            row.put("finishQty", e.getValue()[1]);
            row.put("rate", e.getValue()[0].signum() > 0
                    ? e.getValue()[1].multiply(BigDecimal.valueOf(100)).divide(e.getValue()[0], 1, BigDecimal.ROUND_HALF_UP)
                    : BigDecimal.ZERO);
            productRates.add(row);
        }
        productRates.sort((a, b) -> toBigDecimal(b.get("rate")).compareTo(toBigDecimal(a.get("rate"))));
        if (productRates.size() > 5)
        {
            productRates = productRates.subList(0, 5);
        }

        result.put("funnel", funnel);
        result.put("gantt", gantt);
        result.put("alarms", alarms);
        result.put("productRates", productRates);
        result.put("woStatusCount", woStatusCount);
        return success(result);
    }

    private java.util.Map<String, Object> stage(String name, Integer count, BigDecimal qty)
    {
        java.util.Map<String, Object> m = new java.util.HashMap<>();
        m.put("name", name);
        m.put("count", count);
        m.put("qty", qty);
        return m;
    }

    private BigDecimal toBigDecimal(Object v)
    {
        if (v == null)
        {
            return BigDecimal.ZERO;
        }
        if (v instanceof BigDecimal)
        {
            return (BigDecimal) v;
        }
        try
        {
            return new BigDecimal(String.valueOf(v));
        }
        catch (NumberFormatException e)
        {
            return BigDecimal.ZERO;
        }
    }
}
