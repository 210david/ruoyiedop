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
import com.ruoyi.wms.domain.WmsLogisticsWaybill;
import com.ruoyi.wms.service.IWmsLogisticsWaybillService;
import jakarta.servlet.http.HttpServletResponse;

@RestController
@RequestMapping("/wms/logistics")
public class WmsLogisticsWaybillController extends BaseController
{
    @Autowired
    private IWmsLogisticsWaybillService wmsLogisticsWaybillService;

    @PreAuthorize("@ss.hasPermi('wms:logistics:list')")
    @GetMapping("/list")
    public TableDataInfo list(WmsLogisticsWaybill waybill)
    {
        startPage();
        List<WmsLogisticsWaybill> list = wmsLogisticsWaybillService.selectWaybillList(waybill);
        return getDataTable(list);
    }

    @Log(title = "物流管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('wms:logistics:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, WmsLogisticsWaybill waybill)
    {
        List<WmsLogisticsWaybill> list = wmsLogisticsWaybillService.selectWaybillList(waybill);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, waybill);
        ExcelUtil<WmsLogisticsWaybill> util = new ExcelUtil<>(WmsLogisticsWaybill.class);
        util.exportExcel(response, list, "物流运单数据");
    }

    @PreAuthorize("@ss.hasPermi('wms:logistics:query')")
    @GetMapping(value = "/{waybillId}")
    public AjaxResult getInfo(@PathVariable("waybillId") Long waybillId)
    {
        return AjaxResult.success(wmsLogisticsWaybillService.selectWaybillById(waybillId));
    }

    @Log(title = "物流管理", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('wms:logistics:add')")
    @PostMapping
    public AjaxResult add(@RequestBody WmsLogisticsWaybill waybill)
    {
        return toAjax(wmsLogisticsWaybillService.insertWaybill(waybill));
    }

    @Log(title = "物流管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('wms:logistics:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody WmsLogisticsWaybill waybill)
    {
        return toAjax(wmsLogisticsWaybillService.updateWaybill(waybill));
    }

    @Log(title = "物流管理", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('wms:logistics:remove')")
    @DeleteMapping("/{waybillIds}")
    public AjaxResult remove(@PathVariable Long[] waybillIds)
    {
        return toAjax(wmsLogisticsWaybillService.deleteWaybillByIds(waybillIds));
    }

    @Log(title = "运单发货", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('wms:logistics:edit')")
    @PutMapping("/ship/{waybillId}")
    public AjaxResult ship(@PathVariable Long waybillId)
    {
        return toAjax(wmsLogisticsWaybillService.shipWaybill(waybillId));
    }

    @Log(title = "运单签收", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('wms:logistics:edit')")
    @PutMapping("/sign/{waybillId}")
    public AjaxResult sign(@PathVariable Long waybillId)
    {
        return toAjax(wmsLogisticsWaybillService.signWaybill(waybillId));
    }

    @Log(title = "运单作废", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('wms:logistics:edit')")
    @PutMapping("/void/{waybillId}")
    public AjaxResult voidOrder(@PathVariable Long waybillId)
    {
        return toAjax(wmsLogisticsWaybillService.voidWaybill(waybillId));
    }
}
