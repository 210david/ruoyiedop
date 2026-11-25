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
import com.ruoyi.hr.domain.HrTrainingRecord;
import com.ruoyi.hr.service.IHrTrainingRecordService;
import jakarta.servlet.http.HttpServletResponse;

@RestController
@RequestMapping("/hr/training/record")
public class HrTrainingRecordController extends BaseController
{
    @Autowired
    private IHrTrainingRecordService hrTrainingRecordService;

    @PreAuthorize("@ss.hasPermi('hr:training:record:list')")
    @GetMapping("/list")
    public TableDataInfo list(HrTrainingRecord record)
    {
        startPage();
        List<HrTrainingRecord> list = hrTrainingRecordService.selectHrTrainingRecordList(record);
        return getDataTable(list);
    }

    @Log(title = "培训记录", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('hr:training:record:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, HrTrainingRecord record)
    {
        List<HrTrainingRecord> list = hrTrainingRecordService.selectHrTrainingRecordList(record);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, record);
        ExcelUtil<HrTrainingRecord> util = new ExcelUtil<>(HrTrainingRecord.class);
        util.exportExcel(response, list, "培训记录");
    }

    @PreAuthorize("@ss.hasPermi('hr:training:record:query')")
    @GetMapping(value = "/{recordId}")
    public AjaxResult getInfo(@PathVariable("recordId") Long recordId)
    {
        return AjaxResult.success(hrTrainingRecordService.selectHrTrainingRecordById(recordId));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:record:add')")
    @Log(title = "培训记录", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody HrTrainingRecord record)
    {
        hrTrainingRecordService.insertHrTrainingRecord(record);
        AjaxResult ajax = AjaxResult.success();
        ajax.put("recordId", record.getRecordId());
        return ajax;
    }

    @PreAuthorize("@ss.hasPermi('hr:training:record:edit')")
    @Log(title = "培训记录", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody HrTrainingRecord record)
    {
        return toAjax(hrTrainingRecordService.updateHrTrainingRecord(record));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:record:remove')")
    @Log(title = "培训记录", businessType = BusinessType.DELETE)
    @DeleteMapping("/{recordIds}")
    public AjaxResult remove(@PathVariable Long[] recordIds)
    {
        return toAjax(hrTrainingRecordService.deleteHrTrainingRecordByIds(recordIds));
    }
}