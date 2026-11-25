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
import com.ruoyi.hr.domain.HrRecruitCandidate;
import com.ruoyi.hr.service.IHrRecruitCandidateService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 招聘候选人管理
 */
@RestController
@RequestMapping("/hr/recruit/candidate")
public class HrRecruitCandidateController extends BaseController
{
    @Autowired
    private IHrRecruitCandidateService hrRecruitCandidateService;

    @PreAuthorize("@ss.hasPermi('hr:recruit:candidate:list')")
    @GetMapping("/list")
    public TableDataInfo list(HrRecruitCandidate hrRecruitCandidate)
    {
        startPage();
        List<HrRecruitCandidate> list = hrRecruitCandidateService.selectHrRecruitCandidateList(hrRecruitCandidate);
        return getDataTable(list);
    }

    @Log(title = "招聘候选人", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('hr:recruit:candidate:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, HrRecruitCandidate hrRecruitCandidate)
    {
        List<HrRecruitCandidate> list = hrRecruitCandidateService.selectHrRecruitCandidateList(hrRecruitCandidate);
        ExcelUtil<HrRecruitCandidate> util = new ExcelUtil<>(HrRecruitCandidate.class);
        util.exportExcel(response, list, "候选人数据");
    }

    @PreAuthorize("@ss.hasPermi('hr:recruit:candidate:query')")
    @GetMapping(value = "/{candidateId}")
    public AjaxResult getInfo(@PathVariable("candidateId") Long candidateId)
    {
        return AjaxResult.success(hrRecruitCandidateService.selectHrRecruitCandidateById(candidateId));
    }

    @PreAuthorize("@ss.hasPermi('hr:recruit:candidate:add')")
    @Log(title = "招聘候选人", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody HrRecruitCandidate hrRecruitCandidate)
    {
        hrRecruitCandidate.setCreateBy(getUsername());
        return toAjax(hrRecruitCandidateService.insertHrRecruitCandidate(hrRecruitCandidate));
    }

    @PreAuthorize("@ss.hasPermi('hr:recruit:candidate:edit')")
    @Log(title = "招聘候选人", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody HrRecruitCandidate hrRecruitCandidate)
    {
        hrRecruitCandidate.setUpdateBy(getUsername());
        return toAjax(hrRecruitCandidateService.updateHrRecruitCandidate(hrRecruitCandidate));
    }

    @PreAuthorize("@ss.hasPermi('hr:recruit:candidate:remove')")
    @Log(title = "招聘候选人", businessType = BusinessType.DELETE)
    @DeleteMapping("/{candidateIds}")
    public AjaxResult remove(@PathVariable Long[] candidateIds)
    {
        return toAjax(hrRecruitCandidateService.deleteHrRecruitCandidateByIds(candidateIds));
    }
}
