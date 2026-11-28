package com.ruoyi.mk.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.mk.domain.MkAftersale;
import com.ruoyi.mk.service.IMkAftersaleService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 售后管理 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/aftersale")
public class MkAftersaleController extends BaseController
{
    @Autowired
    private IMkAftersaleService mkAftersaleService;

    @PreAuthorize("@ss.hasPermi('marketing:aftersale:list')")
    @GetMapping("/list")
    public TableDataInfo list(MkAftersale aftersale)
    {
        startPage();
        List<MkAftersale> list = mkAftersaleService.selectAftersaleList(aftersale);
        return getDataTable(list);
    }

    @Log(title = "售后管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('marketing:aftersale:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MkAftersale aftersale)
    {
        List<MkAftersale> list = mkAftersaleService.selectAftersaleList(aftersale);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, aftersale);
        ExcelUtil<MkAftersale> util = new ExcelUtil<>(MkAftersale.class);
        util.exportExcel(response, list, "售后管理数据");
    }

    @PreAuthorize("@ss.hasPermi('marketing:aftersale:query')")
    @GetMapping(value = "/{aftersaleId}")
    public AjaxResult getInfo(@PathVariable("aftersaleId") Long aftersaleId)
    {
        return AjaxResult.success(mkAftersaleService.selectAftersaleById(aftersaleId));
    }

    @Log(title = "售后管理", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:aftersale:add')")
    @PostMapping
    public AjaxResult add(@RequestBody MkAftersale aftersale)
    {
        return toAjax(mkAftersaleService.insertAftersale(aftersale));
    }

    @Log(title = "售后管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:aftersale:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody MkAftersale aftersale)
    {
        return toAjax(mkAftersaleService.updateAftersale(aftersale));
    }

    @Log(title = "售后管理", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('marketing:aftersale:remove')")
    @DeleteMapping("/{aftersaleIds}")
    public AjaxResult remove(@PathVariable Long[] aftersaleIds)
    {
        return toAjax(mkAftersaleService.deleteAftersaleByIds(aftersaleIds));
    }

    /** 受理（已登记 → 处理中） */
    @Log(title = "售后受理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:aftersale:edit')")
    @PutMapping("/accept/{aftersaleId}")
    public AjaxResult accept(@PathVariable Long aftersaleId)
    {
        return toAjax(mkAftersaleService.acceptAftersale(aftersaleId));
    }

    /** 完成处理（处理中 → 待确认） */
    @Log(title = "售后处理完成", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:aftersale:edit')")
    @PutMapping("/complete")
    public AjaxResult complete(@RequestBody MkAftersale aftersale)
    {
        return toAjax(mkAftersaleService.completeAftersale(aftersale));
    }

    /** 关闭（待确认 → 已关闭） */
    @Log(title = "售后关闭", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:aftersale:close')")
    @PutMapping("/close/{aftersaleId}")
    public AjaxResult close(@PathVariable Long aftersaleId)
    {
        return toAjax(mkAftersaleService.closeAftersale(aftersaleId));
    }
}
