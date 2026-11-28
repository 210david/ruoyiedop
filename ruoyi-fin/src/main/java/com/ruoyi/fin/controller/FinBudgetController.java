package com.ruoyi.fin.controller;

import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.annotation.RepeatSubmit;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.fin.domain.FinBudget;
import com.ruoyi.fin.service.IFinBudgetService;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 财务预算 Controller
 *
 * <p>【接口规划】
 * <ul>
 *   <li>GET  /fin/budget/list  —— 预算列表（含执行数汇总）</li>
 *   <li>GET  /fin/budget/{id}  —— 预算详情</li>
 *   <li>POST /fin/budget       —— 新增预算</li>
 *   <li>PUT  /fin/budget       —— 修改预算</li>
 *   <li>DELETE /fin/budget/{ids} —— 删除预算（软删）</li>
 *   <li>POST /fin/budget/export —— 导出（含执行数）</li>
 * </ul></p>
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/fin/budget")
public class FinBudgetController extends BaseController
{
    @Autowired
    private IFinBudgetService budgetService;

    /**
     * 查询预算列表（执行数实时汇总自凭证分录）
     */
    @PreAuthorize("@ss.hasPermi('fin:budget:list')")
    @GetMapping("/list")
    public TableDataInfo list(FinBudget budget)
    {
        startPage();
        List<FinBudget> list = budgetService.selectBudgetList(budget);
        return getDataTable(list);
    }

    @PreAuthorize("@ss.hasPermi('fin:budget:query')")
    @GetMapping("/{budgetId}")
    public AjaxResult getInfo(@PathVariable("budgetId") Long budgetId)
    {
        return AjaxResult.success(budgetService.selectBudgetById(budgetId));
    }

    @Log(title = "财务预算", businessType = BusinessType.INSERT)
    @RepeatSubmit()
    @PreAuthorize("@ss.hasPermi('fin:budget:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody FinBudget budget)
    {
        return toAjax(budgetService.insertBudget(budget));
    }

    @Log(title = "财务预算", businessType = BusinessType.UPDATE)
    @RepeatSubmit()
    @PreAuthorize("@ss.hasPermi('fin:budget:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody FinBudget budget)
    {
        return toAjax(budgetService.updateBudget(budget));
    }

    @Log(title = "财务预算", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('fin:budget:remove')")
    @DeleteMapping("/{budgetIds}")
    public AjaxResult remove(@PathVariable Long[] budgetIds)
    {
        return toAjax(budgetService.deleteBudgetByIds(budgetIds));
    }

    @Log(title = "财务预算", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('fin:budget:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, FinBudget budget)
    {
        List<FinBudget> list = budgetService.selectBudgetList(budget);
        ExcelUtil<FinBudget> util = new ExcelUtil<>(FinBudget.class);
        util.exportExcel(response, list, "财务预算数据");
    }
}
