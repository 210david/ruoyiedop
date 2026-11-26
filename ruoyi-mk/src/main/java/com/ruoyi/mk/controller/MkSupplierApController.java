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
import com.ruoyi.mk.domain.billing.SupplierPaymentRequest;
import com.ruoyi.mk.service.IMkSupplierApService;

/**
 * 供应商应付台账与付款管理
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/supplierAp")
public class MkSupplierApController extends BaseController
{
    @Autowired
    private IMkSupplierApService apService;

    /** 应付余额表（每供应商：累计应付/已付/余额，实时汇总） */
    @PreAuthorize("@ss.hasPermi('mk:supplierAp:list')")
    @GetMapping("/balance")
    public AjaxResult balance(@RequestParam(required = false) String supplierName)
    {
        return success(apService.balanceList(supplierName));
    }

    /** 供应商应付明细（逐笔：金额/已付/未付/账龄） */
    @PreAuthorize("@ss.hasPermi('mk:supplierAp:list')")
    @GetMapping("/detail/{supplierId}")
    public AjaxResult detail(@PathVariable Long supplierId)
    {
        return success(apService.detailBySupplier(supplierId));
    }

    /** 未付清进货单（付款登记用） */
    @PreAuthorize("@ss.hasPermi('mk:supplierAp:list')")
    @GetMapping("/unpaid/{supplierId}")
    public AjaxResult unpaid(@PathVariable Long supplierId)
    {
        return success(apService.unpaidPurchases(supplierId));
    }

    /** 付款流水 */
    @PreAuthorize("@ss.hasPermi('mk:supplierAp:list')")
    @GetMapping("/payments")
    public AjaxResult payments(@RequestParam(required = false) Long supplierId)
    {
        return success(apService.paymentList(supplierId));
    }

    /** 付款登记（一笔款核销多张进货单） */
    @PreAuthorize("@ss.hasPermi('mk:supplierAp:pay')")
    @Log(title = "供应商付款", businessType = BusinessType.INSERT)
    @PostMapping("/payment")
    public AjaxResult pay(@RequestBody SupplierPaymentRequest request)
    {
        return success(apService.registerPayment(request));
    }
}
