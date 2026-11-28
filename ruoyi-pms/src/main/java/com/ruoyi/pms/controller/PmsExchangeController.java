package com.ruoyi.pms.controller;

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
import com.ruoyi.pms.domain.PmsExchange;
import com.ruoyi.pms.service.IPmsExchangeService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 采购换货 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/pms/exchange")
public class PmsExchangeController extends BaseController
{
    @Autowired
    private IPmsExchangeService pmsExchangeService;

    @PreAuthorize("@ss.hasPermi('pms:exchange:list')")
    @GetMapping("/list")
    public TableDataInfo list(PmsExchange exchange)
    {
        startPage();
        List<PmsExchange> list = pmsExchangeService.selectExchangeList(exchange);
        return getDataTable(list);
    }

    @Log(title = "采购换货", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('pms:exchange:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, PmsExchange exchange)
    {
        List<PmsExchange> list = pmsExchangeService.selectExchangeList(exchange);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, exchange);
        ExcelUtil<PmsExchange> util = new ExcelUtil<>(PmsExchange.class);
        util.exportExcel(response, list, "采购换货数据");
    }

    @PreAuthorize("@ss.hasPermi('pms:exchange:query')")
    @GetMapping(value = "/{exchangeId}")
    public AjaxResult getInfo(@PathVariable("exchangeId") Long exchangeId)
    {
        return AjaxResult.success(pmsExchangeService.selectExchangeById(exchangeId));
    }

    @Log(title = "采购换货", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('pms:exchange:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody PmsExchange exchange)
    {
        return toAjax(pmsExchangeService.insertExchange(exchange));
    }

    @Log(title = "采购换货", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pms:exchange:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody PmsExchange exchange)
    {
        return toAjax(pmsExchangeService.updateExchange(exchange));
    }

    @Log(title = "采购换货", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('pms:exchange:remove')")
    @DeleteMapping("/{exchangeIds}")
    public AjaxResult remove(@PathVariable Long[] exchangeIds)
    {
        return toAjax(pmsExchangeService.deleteExchangeByIds(exchangeIds));
    }

    /** 审批（status: 1批准 / 2驳回） */
    @Log(title = "采购换货审批", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pms:exchange:edit')")
    @PutMapping("/approve/{exchangeId}")
    public AjaxResult approve(@PathVariable Long exchangeId, @RequestBody PmsExchange param)
    {
        return toAjax(pmsExchangeService.approveExchange(exchangeId, param.getExchangeStatus(), param.getApproveOpinion()));
    }

    /** 完成换货 */
    @Log(title = "采购换货完成", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pms:exchange:edit')")
    @PutMapping("/finish/{exchangeId}")
    public AjaxResult finish(@PathVariable Long exchangeId)
    {
        return toAjax(pmsExchangeService.finishExchange(exchangeId));
    }
}
