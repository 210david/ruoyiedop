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
import com.ruoyi.hr.domain.HrRecruitDemand;
import com.ruoyi.hr.service.IHrRecruitDemandService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 招聘需求管理
 */
@RestController
@RequestMapping("/hr/recruit/demand")
public class HrRecruitDemandController extends BaseController
{
    @Autowired
    private IHrRecruitDemandService hrRecruitDemandService;

    @PreAuthorize("@ss.hasPermi('hr:recruit:demand:list')")
    @GetMapping("/list")
    public TableDataInfo list(HrRecruitDemand hrRecruitDemand)
    {
        startPage();
        List<HrRecruitDemand> list = hrRecruitDemandService.selectHrRecruitDemandList(hrRecruitDemand);
        return getDataTable(list);
    }

    @Log(title = "招聘需求", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('hr:recruit:demand:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, HrRecruitDemand hrRecruitDemand)
    {
        List<HrRecruitDemand> list = hrRecruitDemandService.selectHrRecruitDemandList(hrRecruitDemand);
        ExcelUtil<HrRecruitDemand> util = new ExcelUtil<>(HrRecruitDemand.class);
        util.exportExcel(response, list, "招聘需求数据");
    }

    @PreAuthorize("@ss.hasPermi('hr:recruit:demand:query')")
    @GetMapping(value = "/{demandId}")
    public AjaxResult getInfo(@PathVariable("demandId") Long demandId)
    {
        return AjaxResult.success(hrRecruitDemandService.selectHrRecruitDemandById(demandId));
    }

    @PreAuthorize("@ss.hasPermi('hr:recruit:demand:add')")
    @Log(title = "招聘需求", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody HrRecruitDemand hrRecruitDemand)
    {
        hrRecruitDemand.setCreateBy(getUsername());
        return toAjax(hrRecruitDemandService.insertHrRecruitDemand(hrRecruitDemand));
    }

    @PreAuthorize("@ss.hasPermi('hr:recruit:demand:edit')")
    @Log(title = "招聘需求", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody HrRecruitDemand hrRecruitDemand)
    {
        hrRecruitDemand.setUpdateBy(getUsername());
        return toAjax(hrRecruitDemandService.updateHrRecruitDemand(hrRecruitDemand));
    }

    @PreAuthorize("@ss.hasPermi('hr:recruit:demand:remove')")
    @Log(title = "招聘需求", businessType = BusinessType.DELETE)
    @DeleteMapping("/{demandIds}")
    public AjaxResult remove(@PathVariable Long[] demandIds)
    {
        return toAjax(hrRecruitDemandService.deleteHrRecruitDemandByIds(demandIds));
    }
}
