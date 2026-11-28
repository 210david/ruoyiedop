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
import com.ruoyi.mk.domain.MkQuotation;
import com.ruoyi.mk.service.IMkQuotationService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 报价单 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/quotation")
public class MkQuotationController extends BaseController
{
    @Autowired
    private IMkQuotationService mkQuotationService;

    @PreAuthorize("@ss.hasPermi('marketing:quotation:list')")
    @GetMapping("/list")
    public TableDataInfo list(MkQuotation quotation)
    {
        startPage();
        List<MkQuotation> list = mkQuotationService.selectQuotationList(quotation);
        return getDataTable(list);
    }

    @Log(title = "报价管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('marketing:quotation:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MkQuotation quotation)
    {
        List<MkQuotation> list = mkQuotationService.selectQuotationList(quotation);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, quotation);
        ExcelUtil<MkQuotation> util = new ExcelUtil<>(MkQuotation.class);
        util.exportExcel(response, list, "报价单数据");
    }

    @PreAuthorize("@ss.hasPermi('marketing:quotation:query')")
    @GetMapping(value = "/{quotationId}")
    public AjaxResult getInfo(@PathVariable("quotationId") Long quotationId)
    {
        return AjaxResult.success(mkQuotationService.selectQuotationById(quotationId));
    }

    @Log(title = "报价管理", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:quotation:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody MkQuotation quotation)
    {
        return toAjax(mkQuotationService.insertQuotation(quotation));
    }

    @Log(title = "报价管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:quotation:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody MkQuotation quotation)
    {
        return toAjax(mkQuotationService.updateQuotation(quotation));
    }

    @Log(title = "报价管理", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('marketing:quotation:remove')")
    @DeleteMapping("/{quotationIds}")
    public AjaxResult remove(@PathVariable Long[] quotationIds)
    {
        return toAjax(mkQuotationService.deleteQuotationByIds(quotationIds));
    }

    /**
     * 报价单提交（草稿/已驳回 → 待审核）
     */
    @Log(title = "报价管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:quotation:edit')")
    @PutMapping("/submit/{quotationId}")
    public AjaxResult submit(@PathVariable("quotationId") Long quotationId)
    {
        return toAjax(mkQuotationService.submitQuotation(quotationId));
    }

    /**
     * 报价单作废（草稿/待审核/已审核 → 已作废）
     */
    @Log(title = "报价管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:quotation:cancel')")
    @PutMapping("/void/{quotationId}")
    public AjaxResult voidQuotation(@PathVariable("quotationId") Long quotationId, @RequestParam(required = false) String voidReason)
    {
        return toAjax(mkQuotationService.voidQuotation(quotationId, voidReason));
    }

    /**
     * 报价单审核（待审核 → 已审核/已驳回）
     */
    @Log(title = "报价管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:quotation:approve')")
    @PutMapping("/audit/{quotationId}")
    public AjaxResult audit(@PathVariable("quotationId") Long quotationId, @RequestParam String status,
                            @RequestParam(required = false) String auditOpinion)
    {
        return toAjax(mkQuotationService.auditQuotation(quotationId, status, auditOpinion));
    }

    /**
     * 报价单转销售订单（已审核 → 已转订单，生成销售订单草稿）
     */
    @Log(title = "报价管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:quotation:convert')")
    @PutMapping("/convert/{quotationId}")
    public AjaxResult convert(@PathVariable("quotationId") Long quotationId)
    {
        String orderNo = mkQuotationService.convertToOrder(quotationId);
        return AjaxResult.success("转换成功，已生成销售订单" + orderNo, orderNo);
    }
}
