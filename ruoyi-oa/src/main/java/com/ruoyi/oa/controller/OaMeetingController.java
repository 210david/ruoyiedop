package com.ruoyi.oa.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.oa.domain.OaMeeting;
import com.ruoyi.oa.service.IOaMeetingService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 会议管理
 */
@RestController
@RequestMapping("/oa/meeting")
public class OaMeetingController extends BaseController
{
    @Autowired
    private IOaMeetingService oaMeetingService;

    @PreAuthorize("@ss.hasPermi('oa:meeting:list')")
    @GetMapping("/list")
    public TableDataInfo list(OaMeeting oaMeeting)
    {
        startPage();
        List<OaMeeting> list = oaMeetingService.selectOaMeetingList(oaMeeting);
        return getDataTable(list);
    }

    @Log(title = "会议管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('oa:meeting:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, OaMeeting oaMeeting)
    {
        List<OaMeeting> list = oaMeetingService.selectOaMeetingList(oaMeeting);
        ExcelUtil<OaMeeting> util = new ExcelUtil<>(OaMeeting.class);
        util.exportExcel(response, list, "会议记录");
    }

    @Log(title = "会议管理", businessType = BusinessType.IMPORT)
    @PreAuthorize("@ss.hasPermi('oa:meeting:import')")
    @PostMapping("/importData")
    public AjaxResult importData(MultipartFile file, boolean updateSupport) throws Exception
    {
        ExcelUtil<OaMeeting> util = new ExcelUtil<>(OaMeeting.class);
        List<OaMeeting> meetingList = util.importExcel(file.getInputStream());
        return oaMeetingService.importMeeting(meetingList, updateSupport, getUsername());
    }

    @PostMapping("/importTemplate")
    public void importTemplate(HttpServletResponse response)
    {
        ExcelUtil<OaMeeting> util = new ExcelUtil<>(OaMeeting.class);
        util.importTemplateExcel(response, "会议记录");
    }

    @PreAuthorize("@ss.hasPermi('oa:meeting:query')")
    @GetMapping(value = "/{meetingId}")
    public AjaxResult getInfo(@PathVariable("meetingId") Long meetingId)
    {
        return AjaxResult.success(oaMeetingService.selectOaMeetingById(meetingId));
    }

    @PreAuthorize("@ss.hasPermi('oa:meeting:add')")
    @Log(title = "会议管理", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody OaMeeting oaMeeting)
    {
        oaMeeting.setCreateBy(getUsername());
        return toAjax(oaMeetingService.insertOaMeeting(oaMeeting));
    }

    @PreAuthorize("@ss.hasPermi('oa:meeting:edit')")
    @Log(title = "会议管理", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody OaMeeting oaMeeting)
    {
        oaMeeting.setUpdateBy(getUsername());
        return toAjax(oaMeetingService.updateOaMeeting(oaMeeting));
    }

    @PreAuthorize("@ss.hasPermi('oa:meeting:remove')")
    @Log(title = "会议管理", businessType = BusinessType.DELETE)
    @DeleteMapping("/{meetingIds}")
    public AjaxResult remove(@PathVariable Long[] meetingIds)
    {
        return toAjax(oaMeetingService.deleteOaMeetingByIds(meetingIds));
    }
}
