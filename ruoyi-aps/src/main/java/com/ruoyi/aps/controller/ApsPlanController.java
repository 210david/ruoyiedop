package com.ruoyi.aps.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.aps.domain.ApsPlan;
import com.ruoyi.aps.service.IApsPlanService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 生产计划 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/aps/plan")
public class ApsPlanController extends BaseController
{
    @Autowired
    private IApsPlanService planService;

    /**
     * 查询生产计划列表（分页）
     */
    @PreAuthorize("@ss.hasPermi('aps:plan:list')")
    @GetMapping("/list")
    public TableDataInfo list(ApsPlan plan)
    {
        startPage();
        List<ApsPlan> list = planService.selectPlanList(plan);
        return getDataTable(list);
    }

    /**
     * 导出生产计划
     */
    @Log(title = "生产计划", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('aps:plan:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, ApsPlan plan)
    {
        List<ApsPlan> list = planService.selectPlanList(plan);
        ExcelUtil<ApsPlan> util = new ExcelUtil<>(ApsPlan.class);
        util.exportExcel(response, list, "生产计划数据");
    }

    /**
     * 获取计划详情
     */
    @PreAuthorize("@ss.hasPermi('aps:plan:query')")
    @GetMapping(value = "/{planId}")
    public AjaxResult getInfo(@PathVariable("planId") Long planId)
    {
        return success(planService.selectPlanById(planId));
    }

    /**
     * 新增生产计划（可来源于待排产需求）
     */
    @Log(title = "生产计划", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('aps:plan:add')")
    @PostMapping
    public AjaxResult add(@RequestBody ApsPlan plan)
    {
        return toAjax(planService.insertPlan(plan));
    }

    /**
     * 修改生产计划（编制中/已下发可修改，变更留痕）
     */
    @Log(title = "生产计划", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('aps:plan:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody ApsPlan plan)
    {
        return toAjax(planService.updatePlan(plan));
    }

    /**
     * 计划下发（一键生成生产工单，自动引用生效工艺）
     */
    @Log(title = "计划下发", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('aps:plan:issue')")
    @PutMapping("/issue/{planId}")
    public AjaxResult issue(@PathVariable("planId") Long planId)
    {
        return success(planService.issuePlan(planId));
    }

    /**
     * 计划取消（联动关闭未开工工单）
     */
    @Log(title = "计划取消", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('aps:plan:cancel')")
    @PutMapping("/cancel/{planId}")
    public AjaxResult cancel(@PathVariable("planId") Long planId, @RequestBody(required = false) ApsPlan params)
    {
        String reason = params != null ? params.getCancelReason() : null;
        return toAjax(planService.cancelPlan(planId, reason));
    }

    /**
     * 删除生产计划（软删除）
     */
    @Log(title = "生产计划", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('aps:plan:remove')")
    @DeleteMapping("/{planIds}")
    public AjaxResult remove(@PathVariable Long[] planIds)
    {
        return toAjax(planService.deletePlanByIds(planIds));
    }
}
