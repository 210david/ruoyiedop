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
import com.ruoyi.mk.domain.MkTeam;
import com.ruoyi.mk.service.IMkTeamService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 销售团队 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/team")
public class MkTeamController extends BaseController
{
    @Autowired
    private IMkTeamService mkTeamService;

    @PreAuthorize("@ss.hasPermi('marketing:team:list')")
    @GetMapping("/list")
    public TableDataInfo list(MkTeam team)
    {
        startPage();
        List<MkTeam> list = mkTeamService.selectTeamList(team);
        return getDataTable(list);
    }

    @Log(title = "销售团队", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('marketing:team:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MkTeam team)
    {
        List<MkTeam> list = mkTeamService.selectTeamList(team);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, team);
        ExcelUtil<MkTeam> util = new ExcelUtil<>(MkTeam.class);
        util.exportExcel(response, list, "销售团队数据");
    }

    @PreAuthorize("@ss.hasPermi('marketing:team:query')")
    @GetMapping(value = "/{teamId}")
    public AjaxResult getInfo(@PathVariable("teamId") Long teamId)
    {
        return AjaxResult.success(mkTeamService.selectTeamById(teamId));
    }

    @Log(title = "销售团队", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:team:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody MkTeam team)
    {
        return toAjax(mkTeamService.insertTeam(team));
    }

    @Log(title = "销售团队", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:team:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody MkTeam team)
    {
        return toAjax(mkTeamService.updateTeam(team));
    }

    @Log(title = "销售团队", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('marketing:team:remove')")
    @DeleteMapping("/{teamIds}")
    public AjaxResult remove(@PathVariable Long[] teamIds)
    {
        return toAjax(mkTeamService.deleteTeamByIds(teamIds));
    }
}
