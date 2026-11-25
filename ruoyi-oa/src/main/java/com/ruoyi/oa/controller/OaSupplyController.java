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
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.oa.domain.OaSupply;
import com.ruoyi.oa.service.IOaSupplyService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 办公用品管理
 */
@RestController
@RequestMapping("/oa/supply")
public class OaSupplyController extends BaseController
{
    @Autowired
    private IOaSupplyService oaSupplyService;

    @PreAuthorize("@ss.hasPermi('oa:supply:list')")
    @GetMapping("/list")
    public TableDataInfo list(OaSupply oaSupply)
    {
        startPage();
        List<OaSupply> list = oaSupplyService.selectOaSupplyList(oaSupply);
        return getDataTable(list);
    }

    @Log(title = "办公用品管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('oa:supply:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, OaSupply oaSupply)
    {
        List<OaSupply> list = oaSupplyService.selectOaSupplyList(oaSupply);
        ExcelUtil<OaSupply> util = new ExcelUtil<>(OaSupply.class);
        util.exportExcel(response, list, "办公用品台账");
    }

    @Log(title = "办公用品管理", businessType = BusinessType.IMPORT)
    @PreAuthorize("@ss.hasPermi('oa:supply:import')")
    @PostMapping("/importData")
    public AjaxResult importData(MultipartFile file, boolean updateSupport) throws Exception
    {
        ExcelUtil<OaSupply> util = new ExcelUtil<>(OaSupply.class);
        List<OaSupply> supplyList = util.importExcel(file.getInputStream());
        return oaSupplyService.importSupply(supplyList, updateSupport, getUsername());
    }

    @PostMapping("/importTemplate")
    public void importTemplate(HttpServletResponse response)
    {
        ExcelUtil<OaSupply> util = new ExcelUtil<>(OaSupply.class);
        util.importTemplateExcel(response, "办公用品台账");
    }

    @PreAuthorize("@ss.hasPermi('oa:supply:query')")
    @GetMapping(value = "/{supplyId}")
    public AjaxResult getInfo(@PathVariable("supplyId") Long supplyId)
    {
        return AjaxResult.success(oaSupplyService.selectOaSupplyById(supplyId));
    }

    @PreAuthorize("@ss.hasPermi('oa:supply:add')")
    @Log(title = "办公用品管理", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody OaSupply oaSupply)
    {
        oaSupply.setCreateBy(getUsername());
        return toAjax(oaSupplyService.insertOaSupply(oaSupply));
    }

    @PreAuthorize("@ss.hasPermi('oa:supply:edit')")
    @Log(title = "办公用品管理", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody OaSupply oaSupply)
    {
        oaSupply.setUpdateBy(getUsername());
        return toAjax(oaSupplyService.updateOaSupply(oaSupply));
    }

    @PreAuthorize("@ss.hasPermi('oa:supply:remove')")
    @Log(title = "办公用品管理", businessType = BusinessType.DELETE)
    @DeleteMapping("/{supplyIds}")
    public AjaxResult remove(@PathVariable Long[] supplyIds)
    {
        return toAjax(oaSupplyService.deleteOaSupplyByIds(supplyIds));
    }
}
