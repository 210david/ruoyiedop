package com.ruoyi.mk.controller;

import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.mk.domain.billing.ExchangeRefundRequest;
import com.ruoyi.mk.domain.billing.PurchaseBillingRequest;
import com.ruoyi.mk.domain.billing.SaleExchangeRequest;
import com.ruoyi.mk.service.IMkTradeBillingService;

/**
 * 退货/换货/进货（一步式）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/tradeBilling")
public class MkTradeBillingController extends BaseController
{
    @Autowired
    private IMkTradeBillingService tradeService;

    /** 已通过退货单一键入库（列表操作） */
    @PreAuthorize("@ss.hasPermi('marketing:return:approve') or @ss.hasPermi('mk:returnOrder:add')")
    @Log(title = "销售退货入库", businessType = BusinessType.UPDATE)
    @PostMapping("/saleReturn/stockIn/{returnId}")
    public AjaxResult stockInReturn(@PathVariable("returnId") Long returnId, @RequestBody Map<String, Object> body)
    {
        Object wh = body == null ? null : body.get("warehouseId");
        Long warehouseId = wh == null ? null : Long.valueOf(String.valueOf(wh));
        List<Map<String, Object>> items = null;
        Object itemsObj = body == null ? null : body.get("items");
        if (itemsObj instanceof List)
        {
            items = (List<Map<String, Object>>) itemsObj;
        }
        return success(tradeService.stockInReturn(returnId, warehouseId, items));
    }

    /** 销售换货：换出出库+换入入库同步完成 */
    @PreAuthorize("@ss.hasPermi('mk:order:add')")
    @Log(title = "销售换货开单", businessType = BusinessType.INSERT)
    @PostMapping("/saleExchange")
    public AjaxResult saleExchange(@RequestBody SaleExchangeRequest request)
    {
        return success(tradeService.createSaleExchange(request));
    }

    // ===== 销售换货（订单驱动：草稿/提交） =====

    /** 换货单列表 */
    @PreAuthorize("@ss.hasPermi('mk:order:list')")
    @GetMapping("/saleExchange/list")
    public AjaxResult saleExchangeList(@RequestParam(required = false) String exchangeNo,
                                       @RequestParam(required = false) String customerName,
                                       @RequestParam(required = false) String orderNo,
                                       @RequestParam(required = false) String status,
                                       @RequestParam(required = false) String approveBy,
                                       @RequestParam(required = false) String beginTime,
                                       @RequestParam(required = false) String endTime)
    {
        return success(tradeService.selectExchangeList(exchangeNo, customerName, orderNo, status, approveBy, beginTime, endTime));
    }

    /** 换货单详情（草稿回显） */
    @PreAuthorize("@ss.hasPermi('mk:order:list')")
    @GetMapping("/saleExchange/{exchangeId}")
    public AjaxResult saleExchangeInfo(@PathVariable Long exchangeId)
    {
        return success(tradeService.selectExchangeDetail(exchangeId));
    }

    /** 保存换货草稿（新建或更新，不过账） */
    @PreAuthorize("@ss.hasPermi('mk:order:add')")
    @Log(title = "销售换货草稿保存", businessType = BusinessType.INSERT)
    @PostMapping("/saleExchange/draft")
    public AjaxResult saveExchangeDraft(@RequestBody SaleExchangeRequest request)
    {
        return success(tradeService.saveExchangeDraft(request));
    }

    /** 提交换货审批（草稿/已驳回 → 待审批，审批通过后自动过账） */
    @PreAuthorize("@ss.hasPermi('marketing:exchange:submit') or @ss.hasPermi('mk:order:add')")
    @Log(title = "销售换货提交审批", businessType = BusinessType.UPDATE)
    @PostMapping("/saleExchange/submit/{exchangeId}")
    public AjaxResult submitExchangeDraft(@PathVariable Long exchangeId, @RequestBody SaleExchangeRequest request)
    {
        return success(tradeService.submitExchangeDraft(exchangeId, request));
    }

    /** 审批换货（通过 → 已完成并双向过账；驳回 → 可修改后重新提交） */
    @PreAuthorize("@ss.hasPermi('marketing:exchange:approve')")
    @Log(title = "销售换货审批", businessType = BusinessType.UPDATE)
    @PutMapping("/saleExchange/approve/{exchangeId}/{approved}")
    public AjaxResult approveExchange(@PathVariable Long exchangeId,
                                      @PathVariable boolean approved,
                                      @RequestParam(required = false) String opinion)
    {
        return toAjax(tradeService.approveExchange(exchangeId, approved, opinion));
    }

    /** 已通过换货单一键出入库（列表操作）：换出扣库 + 换入入库 */
    @PreAuthorize("@ss.hasPermi('marketing:exchange:approve')")
    @Log(title = "销售换货出入库", businessType = BusinessType.UPDATE)
    @PostMapping("/saleExchange/posting/{exchangeId}")
    public AjaxResult postExchange(@PathVariable("exchangeId") Long exchangeId)
    {
        return success(tradeService.postExchange(exchangeId));
    }

    /** 换货差额退款（列表操作）：已完成且差额为应付的换货单 */
    @PreAuthorize("@ss.hasPermi('marketing:exchange:approve') or @ss.hasPermi('marketing:payment:edit')")
    @Log(title = "销售换货差额退款", businessType = BusinessType.UPDATE)
    @PostMapping("/saleExchange/refund")
    public AjaxResult refundExchange(@RequestBody ExchangeRefundRequest request)
    {
        return toAjax(tradeService.refundExchange(request));
    }

    /** 删除换货草稿（草稿/已驳回可删） */
    @PreAuthorize("@ss.hasPermi('mk:order:add')")
    @Log(title = "销售换货草稿删除", businessType = BusinessType.DELETE)
    @DeleteMapping("/saleExchange/draft/{exchangeId}")
    public AjaxResult deleteExchangeDraft(@PathVariable Long exchangeId)
    {
        return toAjax(tradeService.deleteExchangeDraft(exchangeId));
    }

    /** 作废换货单（已退款禁止；已完成需反向过账回滚库存与差额） */
    @PreAuthorize("@ss.hasPermi('marketing:exchange:approve')")
    @Log(title = "销售换货作废", businessType = BusinessType.UPDATE)
    @PostMapping("/saleExchange/void/{exchangeId}")
    public AjaxResult voidExchange(@PathVariable Long exchangeId,
                                   @RequestParam(required = false) String voidReason)
    {
        return toAjax(tradeService.voidExchange(exchangeId, voidReason));
    }

    /** 进货开单：保存即入库并回写最新进价 */
    @PreAuthorize("@ss.hasPermi('pms:order:add') or @ss.hasPermi('mk:order:add')")
    @Log(title = "进货开单", businessType = BusinessType.INSERT)
    @PostMapping("/purchase")
    public AjaxResult purchase(@RequestBody PurchaseBillingRequest request)
    {
        return success(tradeService.createPurchaseBilling(request));
    }

    // ===== 打印中心单据查询 =====
    @Autowired
    private com.ruoyi.mk.mapper.MkTradeQueryMapper tradeQueryMapper;

    /** 退货单查询（打印用） */
    @PreAuthorize("@ss.hasPermi('mk:order:list')")
    @GetMapping("/saleReturn/detail")
    public AjaxResult saleReturnDetail(@RequestParam String returnNo)
    {
        return success(tradeQueryMapper.selectSaleReturnForPrint(returnNo));
    }

    /** 换货单查询（打印用） */
    @PreAuthorize("@ss.hasPermi('mk:order:list')")
    @GetMapping("/saleExchange/detail")
    public AjaxResult saleExchangeDetail(@RequestParam String exchangeNo)
    {
        return success(tradeQueryMapper.selectSaleExchangeForPrint(exchangeNo));
    }

    /** 进货单查询（打印用） */
    @PreAuthorize("@ss.hasPermi('pms:order:list') or @ss.hasPermi('mk:order:list')")
    @GetMapping("/purchase/detail")
    public AjaxResult purchaseDetail(@RequestParam String billNo)
    {
        return success(tradeQueryMapper.selectPurchaseForPrint(billNo));
    }
}
