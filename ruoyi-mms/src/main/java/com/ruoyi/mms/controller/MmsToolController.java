package com.ruoyi.mms.controller;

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
import com.ruoyi.mms.domain.MmsTool;
import com.ruoyi.mms.service.IMmsToolService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 用具台账 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mms/tool")
public class MmsToolController extends BaseController
{
    @Autowired
    private IMmsToolService toolService;

    @PreAuthorize("@ss.hasPermi('mms:tool:list')")
    @GetMapping("/list")
    public TableDataInfo list(MmsTool tool)
    {
        startPage();
        List<MmsTool> list = toolService.selectToolList(tool);
        return getDataTable(list);
    }

    @Log(title = "用具台账", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('mms:tool:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MmsTool tool)
    {
        List<MmsTool> list = toolService.selectToolList(tool);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, tool);
        ExcelUtil<MmsTool> util = new ExcelUtil<>(MmsTool.class);
        util.exportExcel(response, list, "用具台账");
    }

    @PreAuthorize("@ss.hasPermi('mms:tool:query')")
    @GetMapping(value = "/{toolId}")
    public AjaxResult getInfo(@PathVariable("toolId") Long toolId)
    {
        return AjaxResult.success(toolService.selectToolById(toolId));
    }

    @Log(title = "用具台账", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('mms:tool:add')")
    @PostMapping
    public AjaxResult add(@RequestBody MmsTool tool)
    {
        return toAjax(toolService.insertTool(tool));
    }

    @Log(title = "用具台账", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('mms:tool:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody MmsTool tool)
    {
        return toAjax(toolService.updateTool(tool));
    }

    @Log(title = "用具台账", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('mms:tool:remove')")
    @DeleteMapping("/{toolIds}")
    public AjaxResult remove(@PathVariable Long[] toolIds)
    {
        return toAjax(toolService.deleteToolByIds(toolIds));
    }
}
