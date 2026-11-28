package com.ruoyi.mk.controller;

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
import com.ruoyi.mk.domain.MkExchange;
import com.ruoyi.mk.service.IMkExchangeService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 销售换货 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/exchange")
public class MkExchangeController extends BaseController
{
    @Autowired
    private IMkExchangeService mkExchangeService;

    @PreAuthorize("@ss.hasPermi('marketing:exchange:list')")
    @GetMapping("/list")
    public TableDataInfo list(MkExchange exchange)
    {
        startPage();
        List<MkExchange> list = mkExchangeService.selectExchangeList(exchange);
        return getDataTable(list);
    }

    @Log(title = "销售换货", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('marketing:exchange:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MkExchange exchange)
    {
        List<MkExchange> list = mkExchangeService.selectExchangeList(exchange);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, exchange);
        ExcelUtil<MkExchange> util = new ExcelUtil<>(MkExchange.class);
        util.exportExcel(response, list, "销售换货数据");
    }

    @PreAuthorize("@ss.hasPermi('marketing:exchange:query')")
    @GetMapping(value = "/{exchangeId}")
    public AjaxResult getInfo(@PathVariable("exchangeId") Long exchangeId)
    {
        return AjaxResult.success(mkExchangeService.selectExchangeById(exchangeId));
    }

    @Log(title = "销售换货", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:exchange:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody MkExchange exchange)
    {
        return toAjax(mkExchangeService.insertExchange(exchange));
    }

    @Log(title = "销售换货", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:exchange:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody MkExchange exchange)
    {
        return toAjax(mkExchangeService.updateExchange(exchange));
    }

    @Log(title = "销售换货", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('marketing:exchange:remove')")
    @DeleteMapping("/{exchangeIds}")
    public AjaxResult remove(@PathVariable Long[] exchangeIds)
    {
        return toAjax(mkExchangeService.deleteExchangeByIds(exchangeIds));
    }

    /** 审批（status: 1批准 / 2驳回） */
    @Log(title = "销售换货审批", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:exchange:edit')")
    @PutMapping("/approve/{exchangeId}")
    public AjaxResult approve(@PathVariable Long exchangeId, @RequestBody MkExchange param)
    {
        return toAjax(mkExchangeService.approveExchange(exchangeId, param.getExchangeStatus(), param.getApproveOpinion()));
    }

    /** 完成换货 */
    @Log(title = "销售换货完成", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:exchange:edit')")
    @PutMapping("/finish/{exchangeId}")
    public AjaxResult finish(@PathVariable Long exchangeId)
    {
        return toAjax(mkExchangeService.finishExchange(exchangeId));
    }
}
