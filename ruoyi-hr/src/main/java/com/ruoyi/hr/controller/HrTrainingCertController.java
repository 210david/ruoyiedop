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
import com.ruoyi.hr.domain.HrTrainingCert;
import com.ruoyi.hr.service.IHrTrainingCertService;
import jakarta.servlet.http.HttpServletResponse;

@RestController
@RequestMapping("/hr/training/cert")
public class HrTrainingCertController extends BaseController
{
    @Autowired
    private IHrTrainingCertService hrTrainingCertService;

    @PreAuthorize("@ss.hasPermi('hr:training:cert:list')")
    @GetMapping("/list")
    public TableDataInfo list(HrTrainingCert cert)
    {
        startPage();
        List<HrTrainingCert> list = hrTrainingCertService.selectHrTrainingCertList(cert);
        return getDataTable(list);
    }

    @Log(title = "培训证书", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('hr:training:cert:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, HrTrainingCert cert)
    {
        List<HrTrainingCert> list = hrTrainingCertService.selectHrTrainingCertList(cert);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, cert);
        ExcelUtil<HrTrainingCert> util = new ExcelUtil<>(HrTrainingCert.class);
        util.exportExcel(response, list, "培训证书");
    }

    @PreAuthorize("@ss.hasPermi('hr:training:cert:query')")
    @GetMapping(value = "/{certId}")
    public AjaxResult getInfo(@PathVariable("certId") Long certId)
    {
        return AjaxResult.success(hrTrainingCertService.selectHrTrainingCertById(certId));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:cert:add')")
    @Log(title = "培训证书", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody HrTrainingCert cert)
    {
        return toAjax(hrTrainingCertService.insertHrTrainingCert(cert));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:cert:edit')")
    @Log(title = "培训证书", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody HrTrainingCert cert)
    {
        return toAjax(hrTrainingCertService.updateHrTrainingCert(cert));
    }

    @PreAuthorize("@ss.hasPermi('hr:training:cert:remove')")
    @Log(title = "培训证书", businessType = BusinessType.DELETE)
    @DeleteMapping("/{certIds}")
    public AjaxResult remove(@PathVariable Long[] certIds)
    {
        return toAjax(hrTrainingCertService.deleteHrTrainingCertByIds(certIds));
    }
}
