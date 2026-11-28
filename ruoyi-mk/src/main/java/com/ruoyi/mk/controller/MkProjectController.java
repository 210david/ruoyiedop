package com.ruoyi.mk.controller;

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
import com.ruoyi.mk.domain.MkProject;
import com.ruoyi.mk.service.IMkProjectService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 销售项目 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/project")
public class MkProjectController extends BaseController
{
    @Autowired
    private IMkProjectService mkProjectService;

    @PreAuthorize("@ss.hasPermi('marketing:project:list')")
    @GetMapping("/list")
    public TableDataInfo list(MkProject project)
    {
        startPage();
        List<MkProject> list = mkProjectService.selectProjectList(project);
        return getDataTable(list);
    }

    @Log(title = "销售项目", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('marketing:project:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MkProject project)
    {
        List<MkProject> list = mkProjectService.selectProjectList(project);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, project);
        ExcelUtil<MkProject> util = new ExcelUtil<>(MkProject.class);
        util.exportExcel(response, list, "销售项目数据");
    }

    @PreAuthorize("@ss.hasPermi('marketing:project:query')")
    @GetMapping(value = "/{projectId}")
    public AjaxResult getInfo(@PathVariable("projectId") Long projectId)
    {
        return AjaxResult.success(mkProjectService.selectProjectById(projectId));
    }

    @Log(title = "销售项目", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:project:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody MkProject project)
    {
        return toAjax(mkProjectService.insertProject(project));
    }

    @Log(title = "销售项目", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:project:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody MkProject project)
    {
        return toAjax(mkProjectService.updateProject(project));
    }

    @Log(title = "销售项目", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('marketing:project:remove')")
    @DeleteMapping("/{projectIds}")
    public AjaxResult remove(@PathVariable Long[] projectIds)
    {
        return toAjax(mkProjectService.deleteProjectByIds(projectIds));
    }
}
