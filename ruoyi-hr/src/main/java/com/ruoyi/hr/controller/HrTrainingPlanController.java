package com.ruoyi.hr.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.hr.domain.HrTrainingPlan;
import com.ruoyi.hr.service.IHrTrainingPlanService;
import jakarta.servlet.http.HttpServletResponse;

@RestController
@RequestMapping("/hr/training/plan")
public class HrTrainingPlanController extends BaseController
{
    @Autowired
    private IHrTrainingPlanService hrTrainingPlanService;

    @PreAuthorize("@ss.hasPermi('hr:training:plan:list')")
    @GetMapping("/list")
    public TableDataInfo list(HrTrainingPlan plan)
    {
        startPage();
        List<HrTrainingPlan> list = hrTrainingPlanService.selectHrTrainingPlanList(plan);
        return getDataTable(list);
    }

    @Log(title = "培训计划", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('hr:training:plan:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, HrTrainingPlan plan)
    {
        List<HrTrainingPlan> list = hrTrainingPlanService.selectHrTrainingPlanList(plan);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, plan);
        ExcelUtil<HrTrainingPlan> util = new ExcelUtil<>(HrTrainingPlan.class);
        util.exportExcel(response, list, "培训计划");
    }

    @PreAuthorize("@ss.hasPermi('hr:training:plan:query')")
    @GetMapping(value = "/{planId}")
    public AjaxResult getInfo(@PathVariable("planId") Long planId)
    {
        return AjaxResult.success(hrTrainingPlanService.selectHrTrainingPlanById(planId));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:plan:add')")
    @Log(title = "培训计划", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody HrTrainingPlan plan)
    {
        return toAjax(hrTrainingPlanService.insertHrTrainingPlan(plan));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:plan:edit')")
    @Log(title = "培训计划", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody HrTrainingPlan plan)
    {
        return toAjax(hrTrainingPlanService.updateHrTrainingPlan(plan));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:plan:remove')")
    @Log(title = "培训计划", businessType = BusinessType.DELETE)
    @DeleteMapping("/{planIds}")
    public AjaxResult remove(@PathVariable Long[] planIds)
    {
        return toAjax(hrTrainingPlanService.deleteHrTrainingPlanByIds(planIds));
    }

    /** 开始执行培训计划 */
    @PreAuthorize("@ss.hasPermi('hr:training:plan:edit')")
    @Log(title = "培训计划", businessType = BusinessType.UPDATE)
    @PutMapping("/start/{planId}")
    public AjaxResult start(@PathVariable Long planId)
    {
        return toAjax(hrTrainingPlanService.startPlan(planId));
    }

    /** 完成培训计划 */
    @PreAuthorize("@ss.hasPermi('hr:training:plan:edit')")
    @Log(title = "培训计划", businessType = BusinessType.UPDATE)
    @PutMapping("/complete/{planId}")
    public AjaxResult complete(@PathVariable Long planId)
    {
        return toAjax(hrTrainingPlanService.completePlan(planId));
    }

    /** 取消培训计划 */
    @PreAuthorize("@ss.hasPermi('hr:training:plan:edit')")
    @Log(title = "培训计划", businessType = BusinessType.UPDATE)
    @PutMapping("/cancel/{planId}")
    public AjaxResult cancel(@PathVariable Long planId)
    {
        return toAjax(hrTrainingPlanService.cancelPlan(planId));
    }
}