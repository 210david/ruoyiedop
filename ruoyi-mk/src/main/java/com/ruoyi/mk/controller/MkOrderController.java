package com.ruoyi.mk.controller;

import java.util.List;
import java.util.List;
import java.util.Map;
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
import com.ruoyi.mk.domain.MkOrder;
import com.ruoyi.mk.service.IMkOrderService;
import com.ruoyi.mk.service.IMkSaleBillingService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 订单 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/order")
public class MkOrderController extends BaseController
{
    @Autowired
    private IMkOrderService mkOrderService;

    @Autowired
    private IMkSaleBillingService saleBillingService;

    @PreAuthorize("@ss.hasPermi('marketing:order:list')")
    @GetMapping("/list")
    public TableDataInfo list(MkOrder order)
    {
        startPage();
        List<MkOrder> list = mkOrderService.selectOrderList(order);
        return getDataTable(list);
    }

    /**
     * 业务单据可选订单（return=退货，exchange=换货）
     */
    @GetMapping("/options/{bizType}")
    public AjaxResult bizOrderOptions(@PathVariable("bizType") String bizType)
    {
        return AjaxResult.success(mkOrderService.selectBizOrderOptions(bizType));
    }

    @Log(title = "订单管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('marketing:order:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MkOrder order)
    {
        List<MkOrder> list = mkOrderService.selectOrderList(order);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, order);
        ExcelUtil<MkOrder> util = new ExcelUtil<>(MkOrder.class);
        util.exportExcel(response, list, "订单数据");
    }

    @PreAuthorize("@ss.hasPermi('marketing:order:query')")
    @GetMapping(value = "/{orderId}")
    public AjaxResult getInfo(@PathVariable("orderId") Long orderId)
    {
        return AjaxResult.success(mkOrderService.selectOrderById(orderId));
    }

    /** 订单商品的可退/可换明细（已发货 - 已退货 - 已换回） */
    @PreAuthorize("@ss.hasPermi('marketing:order:query')")
    @GetMapping(value = "/{orderId}/returnable-items")
    public AjaxResult returnableItems(@PathVariable("orderId") Long orderId)
    {
        return AjaxResult.success(mkOrderService.selectOrderReturnableItems(orderId));
    }

    @Log(title = "订单管理", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:order:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody MkOrder order)
    {
        // 新增页「保存」：落草稿态
        return toAjax(mkOrderService.insertOrder(order));
    }

    /**
     * 新增并直接提交审批（新增页「提交」按钮）
     */
    @Log(title = "订单管理", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:order:add')")
    @PostMapping("/addSubmit")
    public AjaxResult addSubmit(@Validated @RequestBody MkOrder order)
    {
        // 新增页「提交」：保存后直接进入待审核
        return toAjax(mkOrderService.insertAndSubmitOrder(order));
    }

    @Log(title = "订单管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:order:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody MkOrder order)
    {
        return toAjax(mkOrderService.updateOrder(order));
    }

    @Log(title = "订单管理", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('marketing:order:remove')")
    @DeleteMapping("/{orderIds}")
    public AjaxResult remove(@PathVariable Long[] orderIds)
    {
        return toAjax(mkOrderService.deleteOrderByIds(orderIds));
    }

    /**
     * 已审核订单开单出库（列表操作）：按本次数量扣减库存、生成出库单与发货单
     * body: { warehouseId, items: [{itemId, quantity}] }，items 为空表示按剩余数量全量出库
     */
    @Log(title = "订单管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:order:edit')")
    @PostMapping("/outbound/{orderId}")
    public AjaxResult outbound(@PathVariable("orderId") Long orderId, @RequestBody Map<String, Object> body)
    {
        Object wh = body == null ? null : body.get("warehouseId");
        Long warehouseId = wh == null ? null : Long.valueOf(String.valueOf(wh));
        List<Map<String, Object>> items = null;
        Object itemsObj = body == null ? null : body.get("items");
        if (itemsObj instanceof List)
        {
            items = (List<Map<String, Object>>) itemsObj;
        }
        return AjaxResult.success(saleBillingService.outboundOrder(orderId, warehouseId, items));
    }

    /**
     * 开单出库弹窗可用库存：按订单明细商品返回 物料 -> 仓库 -> 可用库存（qty - lock_qty）映射
     * 供「可出库」列展示（仓库库存口径）与多仓分配前端预校验
     */
    @PreAuthorize("@ss.hasPermi('marketing:order:edit')")
    @GetMapping("/outboundStock/{orderId}")
    public AjaxResult outboundStock(@PathVariable("orderId") Long orderId)
    {
        return AjaxResult.success(saleBillingService.getOutboundStock(orderId));
    }

    /**
     * 销售开单冲红（红字反冲）：镜像负数出库单 + 库存回补 + 发货单取消，订单回到已审核可重新开单
     */
    @Log(title = "订单管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:order:red')")
    @PutMapping("/red/{orderId}")
    public AjaxResult redReverse(@PathVariable("orderId") Long orderId, @RequestParam("redReason") String redReason)
    {
        return AjaxResult.success(saleBillingService.redReverseOrder(orderId, redReason));
    }

    /**
     * 订单发货（支持多次发货）
     */
    @Log(title = "订单管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:order:deliver')")
    @PutMapping("/deliver")
    public AjaxResult deliver(@RequestBody MkOrder order)
    {
        return toAjax(mkOrderService.deliverOrder(order));
    }

    /**
     * 订单提交（草稿/已驳回 → 待审核）
     */
    @Log(title = "订单管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:order:edit')")
    @PutMapping("/submit/{orderId}")
    public AjaxResult submit(@PathVariable("orderId") Long orderId)
    {
        return toAjax(mkOrderService.submitOrder(orderId));
    }

    /**
     * 订单作废（草稿/待审核/已审核/部分发货 → 已作废）
     */
    @Log(title = "订单管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:order:cancel')")
    @PutMapping("/void/{orderId}")
    public AjaxResult voidOrder(@PathVariable("orderId") Long orderId, @RequestParam(required = false) String voidReason)
    {
        return toAjax(mkOrderService.voidOrder(orderId, voidReason));
    }

    /**
     * 订单审核（待审核 → 已审核/已驳回）
     */
    @Log(title = "订单管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:order:approve')")
    @PutMapping("/audit/{orderId}")
    public AjaxResult audit(@PathVariable("orderId") Long orderId, @RequestParam String status,
                            @RequestParam(required = false) String auditOpinion)
    {
        return toAjax(mkOrderService.auditOrder(orderId, status, auditOpinion));
    }
}
