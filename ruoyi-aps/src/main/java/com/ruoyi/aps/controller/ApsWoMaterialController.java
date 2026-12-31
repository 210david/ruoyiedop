package com.ruoyi.aps.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.aps.domain.ApsWoMaterial;
import com.ruoyi.aps.service.IApsWoMaterialService;

/**
 * APS 工单物料需求 Controller（排程→仓储领料/采购缺口线索）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/aps/material")
public class ApsWoMaterialController extends BaseController
{
    @Autowired
    private IApsWoMaterialService materialService;

    @PreAuthorize("@ss.hasPermi('aps:material:list')")
    @GetMapping("/list")
    public TableDataInfo list(ApsWoMaterial material)
    {
        startPage();
        return getDataTable(materialService.selectMaterialList(material));
    }

    @PreAuthorize("@ss.hasPermi('aps:material:export')")
    @PostMapping("/export")
    public void export(jakarta.servlet.http.HttpServletResponse response, ApsWoMaterial material)
    {
        List<ApsWoMaterial> list = materialService.selectMaterialList(material);
        com.ruoyi.common.utils.poi.ExcelUtil<ApsWoMaterial> util = new com.ruoyi.common.utils.poi.ExcelUtil<>(ApsWoMaterial.class);
        util.exportExcel(response, list, "工单物料需求数据");
    }

    @PreAuthorize("@ss.hasPermi('aps:material:query')")
    @GetMapping(value = "/{materialReqId}")
    public AjaxResult getInfo(@PathVariable("materialReqId") Long materialReqId)
    {
        return success(materialService.selectMaterialById(materialReqId));
    }

    @Log(title = "工单物料需求", businessType = com.ruoyi.common.enums.BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('aps:material:add')")
    @PostMapping
    public AjaxResult add(@RequestBody ApsWoMaterial material)
    {
        return toAjax(materialService.insertMaterial(material));
    }

    @Log(title = "工单物料需求", businessType = com.ruoyi.common.enums.BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('aps:material:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody ApsWoMaterial material)
    {
        return toAjax(materialService.updateMaterial(material));
    }

    @Log(title = "工单物料需求", businessType = com.ruoyi.common.enums.BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('aps:material:remove')")
    @DeleteMapping("/{materialReqIds}")
    public AjaxResult remove(@PathVariable Long[] materialReqIds)
    {
        return toAjax(materialService.deleteMaterialByIds(materialReqIds));
    }

    /**
     * 仓储领料回写（累计已领数量，缺口自动预警）
     */
    @Log(title = "工单领料回写", businessType = com.ruoyi.common.enums.BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('aps:material:issue')")
    @PutMapping("/issue/{materialReqId}")
    public AjaxResult issue(@PathVariable("materialReqId") Long materialReqId,
            @RequestBody ApsWoMaterial body)
    {
        return toAjax(materialService.issueMaterial(materialReqId, body == null ? null : body.getIssuedQty(),
                SecurityUtils.getUsername()));
    }
}
