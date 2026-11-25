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
import com.ruoyi.hr.domain.HrTrainingCourse;
import com.ruoyi.hr.service.IHrTrainingCourseService;
import jakarta.servlet.http.HttpServletResponse;

@RestController
@RequestMapping("/hr/training/course")
public class HrTrainingCourseController extends BaseController
{
    @Autowired
    private IHrTrainingCourseService hrTrainingCourseService;

    @PreAuthorize("@ss.hasPermi('hr:training:course:list')")
    @GetMapping("/list")
    public TableDataInfo list(HrTrainingCourse course)
    {
        startPage();
        List<HrTrainingCourse> list = hrTrainingCourseService.selectHrTrainingCourseList(course);
        return getDataTable(list);
    }

    @Log(title = "培训课程", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('hr:training:course:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, HrTrainingCourse course)
    {
        List<HrTrainingCourse> list = hrTrainingCourseService.selectHrTrainingCourseList(course);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, course);
        ExcelUtil<HrTrainingCourse> util = new ExcelUtil<>(HrTrainingCourse.class);
        util.exportExcel(response, list, "培训课程");
    }

    @PreAuthorize("@ss.hasPermi('hr:training:course:query')")
    @GetMapping(value = "/{courseId}")
    public AjaxResult getInfo(@PathVariable("courseId") Long courseId)
    {
        return AjaxResult.success(hrTrainingCourseService.selectHrTrainingCourseById(courseId));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:course:add')")
    @Log(title = "培训课程", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody HrTrainingCourse course)
    {
        return toAjax(hrTrainingCourseService.insertHrTrainingCourse(course));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:course:edit')")
    @Log(title = "培训课程", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody HrTrainingCourse course)
    {
        return toAjax(hrTrainingCourseService.updateHrTrainingCourse(course));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:course:remove')")
    @Log(title = "培训课程", businessType = BusinessType.DELETE)
    @DeleteMapping("/{courseIds}")
    public AjaxResult remove(@PathVariable Long[] courseIds)
    {
        return toAjax(hrTrainingCourseService.deleteHrTrainingCourseByIds(courseIds));
    }
}
