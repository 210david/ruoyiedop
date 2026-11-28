package com.ruoyi.wms.controller;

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
import com.ruoyi.wms.domain.WmsPackage;
import com.ruoyi.wms.service.IWmsPackageService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 包装台账 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/wms/package")
public class WmsPackageController extends BaseController
{
    @Autowired
    private IWmsPackageService packageService;

    @PreAuthorize("@ss.hasPermi('wms:package:list')")
    @GetMapping("/list")
    public TableDataInfo list(WmsPackage pkg)
    {
        startPage();
        List<WmsPackage> list = packageService.selectPackageList(pkg);
        return getDataTable(list);
    }

    @Log(title = "包装台账", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('wms:package:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, WmsPackage pkg)
    {
        List<WmsPackage> list = packageService.selectPackageList(pkg);
        ExcelUtil<WmsPackage> util = new ExcelUtil<>(WmsPackage.class);
        util.exportExcel(response, list, "包装台账");
    }

    @PreAuthorize("@ss.hasPermi('wms:package:query')")
    @GetMapping(value = "/{packageId}")
    public AjaxResult getInfo(@PathVariable("packageId") Long packageId)
    {
        return AjaxResult.success(packageService.selectPackageById(packageId));
    }

    @Log(title = "包装台账", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('wms:package:add')")
    @PostMapping
    public AjaxResult add(@RequestBody WmsPackage pkg)
    {
        return toAjax(packageService.insertPackage(pkg));
    }

    @Log(title = "包装台账", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('wms:package:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody WmsPackage pkg)
    {
        return toAjax(packageService.updatePackage(pkg));
    }

    @Log(title = "包装台账", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('wms:package:remove')")
    @DeleteMapping("/{packageIds}")
    public AjaxResult remove(@PathVariable Long[] packageIds)
    {
        return toAjax(packageService.deletePackageByIds(packageIds));
    }
}
