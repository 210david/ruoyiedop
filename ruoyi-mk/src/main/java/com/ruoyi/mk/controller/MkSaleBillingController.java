package com.ruoyi.mk.controller;

import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.mk.domain.billing.SaleBillingRequest;
import com.ruoyi.mk.service.IMkSaleBillingService;

/**
 * 销售开单（快速模式：开单即出货）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/saleBilling")
public class MkSaleBillingController extends BaseController
{
    @Autowired
    private IMkSaleBillingService billingService;

    /** 开单即出库：生成订单+出库单，完成库存扣减与价格回写 */
    @PreAuthorize("@ss.hasPermi('mk:order:add')")
    @Log(title = "销售开单", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult create(@RequestBody SaleBillingRequest request)
    {
        Map<String, Object> result = billingService.createBilling(request);
        return success(result);
    }
}
