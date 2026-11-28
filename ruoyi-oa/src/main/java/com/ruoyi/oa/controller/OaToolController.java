package com.ruoyi.oa.controller;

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
import com.ruoyi.oa.domain.OaTool;
import com.ruoyi.oa.service.IOaToolService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 常用工具 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/oa/tool")
public class OaToolController extends BaseController
{
    @Autowired
    private IOaToolService toolService;

    @PreAuthorize("@ss.hasPermi('oa:tool:list')")
    @GetMapping("/list")
    public TableDataInfo list(OaTool tool)
    {
        startPage();
        List<OaTool> list = toolService.selectOaToolList(tool);
        return getDataTable(list);
    }

    @Log(title = "常用工具", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('oa:tool:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, OaTool tool)
    {
        List<OaTool> list = toolService.selectOaToolList(tool);
        ExcelUtil<OaTool> util = new ExcelUtil<>(OaTool.class);
        util.exportExcel(response, list, "常用工具");
    }

    @PreAuthorize("@ss.hasPermi('oa:tool:query')")
    @GetMapping(value = "/{toolId}")
    public AjaxResult getInfo(@PathVariable("toolId") Long toolId)
    {
        return AjaxResult.success(toolService.selectOaToolById(toolId));
    }

    @Log(title = "常用工具", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('oa:tool:add')")
    @PostMapping
    public AjaxResult add(@RequestBody OaTool tool)
    {
        return toAjax(toolService.insertOaTool(tool));
    }

    @Log(title = "常用工具", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('oa:tool:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody OaTool tool)
    {
        return toAjax(toolService.updateOaTool(tool));
    }

    @Log(title = "常用工具", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('oa:tool:remove')")
    @DeleteMapping("/{toolIds}")
    public AjaxResult remove(@PathVariable Long[] toolIds)
    {
        return toAjax(toolService.deleteOaToolByIds(toolIds));
    }
}
