package com.ruoyi.fin.controller;

import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.annotation.RepeatSubmit;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.fin.domain.FinAsset;
import com.ruoyi.fin.service.IFinAssetService;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 财务固定资产 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/fin/asset")
public class FinAssetController extends BaseController
{
    @Autowired
    private IFinAssetService assetService;

    @PreAuthorize("@ss.hasPermi('fin:asset:list')")
    @GetMapping("/list")
    public TableDataInfo list(FinAsset asset)
    {
        startPage();
        List<FinAsset> list = assetService.selectAssetList(asset);
        return getDataTable(list);
    }

    @PreAuthorize("@ss.hasPermi('fin:asset:query')")
    @GetMapping("/{assetId}")
    public AjaxResult getInfo(@PathVariable("assetId") Long assetId)
    {
        return AjaxResult.success(assetService.selectAssetById(assetId));
    }

    @Log(title = "财务固定资产", businessType = BusinessType.INSERT)
    @RepeatSubmit()
    @PreAuthorize("@ss.hasPermi('fin:asset:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody FinAsset asset)
    {
        return toAjax(assetService.insertAsset(asset));
    }

    @Log(title = "财务固定资产", businessType = BusinessType.UPDATE)
    @RepeatSubmit()
    @PreAuthorize("@ss.hasPermi('fin:asset:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody FinAsset asset)
    {
        return toAjax(assetService.updateAsset(asset));
    }

    @Log(title = "财务固定资产", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('fin:asset:remove')")
    @DeleteMapping("/{assetIds}")
    public AjaxResult remove(@PathVariable Long[] assetIds)
    {
        return toAjax(assetService.deleteAssetByIds(assetIds));
    }

    @Log(title = "财务固定资产", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('fin:asset:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, FinAsset asset)
    {
        List<FinAsset> list = assetService.selectAssetList(asset);
        ExcelUtil<FinAsset> util = new ExcelUtil<>(FinAsset.class);
        util.exportExcel(response, list, "固定资产台账");
    }
}
