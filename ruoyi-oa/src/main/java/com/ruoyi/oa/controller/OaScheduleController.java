package com.ruoyi.oa.controller;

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
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.oa.domain.OaSchedule;
import com.ruoyi.oa.service.IOaScheduleService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 日程日历安排管理
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/oa/schedule")
public class OaScheduleController extends BaseController
{
    @Autowired
    private IOaScheduleService oaScheduleService;

    /**
     * 查询日程列表（支持 owner 过滤：我的日程）
     */
    @PreAuthorize("@ss.hasPermi('oa:schedule:list')")
    @GetMapping("/list")
    public TableDataInfo list(OaSchedule oaSchedule)
    {
        startPage();
        List<OaSchedule> list = oaScheduleService.selectOaScheduleList(oaSchedule);
        return getDataTable(list);
    }

    /**
     * 我的日程（不限分页，供日历视图渲染）
     */
    @PreAuthorize("@ss.hasPermi('oa:schedule:list')")
    @GetMapping("/mine")
    public AjaxResult mine(OaSchedule oaSchedule)
    {
        oaSchedule.setOwner(getUsername());
        return AjaxResult.success(oaScheduleService.selectOaScheduleList(oaSchedule));
    }

    @Log(title = "日程安排", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('oa:schedule:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, OaSchedule oaSchedule)
    {
        List<OaSchedule> list = oaScheduleService.selectOaScheduleList(oaSchedule);
        ExcelUtil<OaSchedule> util = new ExcelUtil<>(OaSchedule.class);
        util.exportExcel(response, list, "日程安排");
    }

    @PreAuthorize("@ss.hasPermi('oa:schedule:query')")
    @GetMapping(value = "/{scheduleId}")
    public AjaxResult getInfo(@PathVariable("scheduleId") Long scheduleId)
    {
        return AjaxResult.success(oaScheduleService.selectOaScheduleById(scheduleId));
    }

    @PreAuthorize("@ss.hasPermi('oa:schedule:add')")
    @Log(title = "日程安排", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody OaSchedule oaSchedule)
    {
        oaSchedule.setCreateBy(getUsername());
        if (StringUtils.isEmpty(oaSchedule.getOwner()))
        {
            oaSchedule.setOwner(getUsername());
        }
        return toAjax(oaScheduleService.insertOaSchedule(oaSchedule));
    }

    @PreAuthorize("@ss.hasPermi('oa:schedule:edit')")
    @Log(title = "日程安排", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody OaSchedule oaSchedule)
    {
        oaSchedule.setUpdateBy(getUsername());
        return toAjax(oaScheduleService.updateOaSchedule(oaSchedule));
    }

    @PreAuthorize("@ss.hasPermi('oa:schedule:remove')")
    @Log(title = "日程安排", businessType = BusinessType.DELETE)
    @DeleteMapping("/{scheduleIds}")
    public AjaxResult remove(@PathVariable Long[] scheduleIds)
    {
        return toAjax(oaScheduleService.deleteOaScheduleByIds(scheduleIds));
    }
}
