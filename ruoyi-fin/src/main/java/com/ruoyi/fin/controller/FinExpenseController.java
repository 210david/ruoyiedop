package com.ruoyi.fin.controller;

import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.annotation.RepeatSubmit;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.fin.domain.FinExpense;
import com.ruoyi.fin.service.IFinExpenseService;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 费用管理 Controller
 *
 * <p>【接口规划】
 * <ul>
 *   <li>GET  /fin/expense/list          —— 费用单列表</li>
 *   <li>GET  /fin/expense/{id}          —— 费用单详情</li>
 *   <li>GET  /fin/expense/summary       —— 费用汇总（按当前筛选条件）</li>
 *   <li>POST /fin/expense               —— 新增费用单（编号自动生成）</li>
 *   <li>PUT  /fin/expense               —— 修改费用单（仅草稿）</li>
 *   <li>PUT  /fin/expense/audit/{id}    —— 审核（auditStatus: 1通过 0驳回）</li>
 *   <li>PUT  /fin/expense/void/{id}     —— 作废</li>
 *   <li>DELETE /fin/expense/{ids}       —— 删除（已审核不可删）</li>
 *   <li>POST /fin/expense/export        —— 导出</li>
 * </ul></p>
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/fin/expense")
public class FinExpenseController extends BaseController
{
    @Autowired
    private IFinExpenseService expenseService;

    /**
     * 查询费用单列表
     */
    @PreAuthorize("@ss.hasPermi('fin:expense:list')")
    @GetMapping("/list")
    public TableDataInfo list(FinExpense expense)
    {
        startPage();
        List<FinExpense> list = expenseService.selectExpenseList(expense);
        return getDataTable(list);
    }

    /**
     * 费用汇总（按当前筛选条件返回总金额与各状态单数）
     */
    @PreAuthorize("@ss.hasPermi('fin:expense:list')")
    @GetMapping("/summary")
    public AjaxResult summary(FinExpense expense)
    {
        FinExpense statQuery = new FinExpense();
        statQuery.setExpenseType(expense.getExpenseType());
        statQuery.setPeriod(expense.getPeriod());
        statQuery.getParams().putAll(expense.getParams());
        Map<String, Object> data = new HashMap<>();
        data.put("totalAmount", expenseService.sumExpenseAmount(expense));
        data.put("stats", expenseService.statByStatus(statQuery));
        return AjaxResult.success(data);
    }

    @PreAuthorize("@ss.hasPermi('fin:expense:query')")
    @GetMapping("/{expenseId}")
    public AjaxResult getInfo(@PathVariable("expenseId") Long expenseId)
    {
        return AjaxResult.success(expenseService.selectExpenseById(expenseId));
    }

    @Log(title = "费用管理", businessType = BusinessType.INSERT)
    @RepeatSubmit()
    @PreAuthorize("@ss.hasPermi('fin:expense:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody FinExpense expense)
    {
        return toAjax(expenseService.insertExpense(expense));
    }

    @Log(title = "费用管理", businessType = BusinessType.UPDATE)
    @RepeatSubmit()
    @PreAuthorize("@ss.hasPermi('fin:expense:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody FinExpense expense)
    {
        return toAjax(expenseService.updateExpense(expense));
    }

    /**
     * 审核费用单（auditStatus: 1=通过，0=驳回）
     */
    @Log(title = "费用审核", businessType = BusinessType.UPDATE)
    @RepeatSubmit()
    @PreAuthorize("@ss.hasPermi('fin:expense:audit')")
    @PutMapping("/audit/{expenseId}")
    public AjaxResult audit(@PathVariable("expenseId") Long expenseId,
                            @RequestParam String auditStatus,
                            @RequestParam(required = false) String auditRemark)
    {
        return toAjax(expenseService.auditExpense(expenseId, auditStatus, auditRemark));
    }

    /**
     * 作废费用单
     */
    @Log(title = "费用作废", businessType = BusinessType.UPDATE)
    @RepeatSubmit()
    @PreAuthorize("@ss.hasPermi('fin:expense:audit')")
    @PutMapping("/void/{expenseId}")
    public AjaxResult voidExpense(@PathVariable("expenseId") Long expenseId)
    {
        return toAjax(expenseService.voidExpense(expenseId));
    }

    @Log(title = "费用管理", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('fin:expense:remove')")
    @DeleteMapping("/{expenseIds}")
    public AjaxResult remove(@PathVariable Long[] expenseIds)
    {
        return toAjax(expenseService.deleteExpenseByIds(expenseIds));
    }

    @Log(title = "费用管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('fin:expense:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, FinExpense expense)
    {
        List<FinExpense> list = expenseService.selectExpenseList(expense);
        ExcelUtil<FinExpense> util = new ExcelUtil<>(FinExpense.class);
        util.exportExcel(response, list, "费用管理数据");
    }
}
