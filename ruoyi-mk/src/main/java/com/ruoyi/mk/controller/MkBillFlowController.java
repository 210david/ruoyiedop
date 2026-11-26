package com.ruoyi.mk.controller;

import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.mk.mapper.MkBillFlowMapper;
import com.ruoyi.mk.mapper.MkSupplierApMapper;

/**
 * 经营流水报表（三层下钻）
 * 第一层：流水总览；第二层：按客户/供应商下钻；第三层：单据明细由前端跳转各单据页面。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/billFlow")
public class MkBillFlowController extends BaseController
{
    @Autowired
    private MkBillFlowMapper flowMapper;

    @Autowired
    private MkSupplierApMapper supplierApMapper;

    /** 第一层：经营流水总览（默认全部类型；redFilter：含冲红/仅正常 normal/仅冲红 reverse） */
    @PreAuthorize("@ss.hasPermi('mk:billFlow:list')")
    @GetMapping("/list")
    public AjaxResult list(@RequestParam(required = false) String beginDate,
                           @RequestParam(required = false) String endDate,
                           @RequestParam(required = false) String billType,
                           @RequestParam(required = false) String keyword,
                           @RequestParam(required = false) String redFilter)
    {
        return success(flowMapper.selectFlowList(beginDate, endDate, billType, keyword, redFilter));
    }

    /** 第二层：客户流水 + 期间汇总（客户对账单数据源） */
    @PreAuthorize("@ss.hasPermi('mk:billFlow:list')")
    @GetMapping("/customer/{customerId}")
    public AjaxResult customerFlow(@PathVariable Long customerId,
                                   @RequestParam(required = false) String beginDate,
                                   @RequestParam(required = false) String endDate)
    {
        Map<String, Object> data = new java.util.HashMap<>();
        data.put("flow", flowMapper.selectCustomerFlow(customerId, beginDate, endDate));
        data.put("summary", flowMapper.selectCustomerSummary(customerId, beginDate, endDate));
        return success(data);
    }

    /** 第二层：供应商应付流水 */
    @PreAuthorize("@ss.hasPermi('mk:billFlow:list')")
    @GetMapping("/supplier/{supplierId}")
    public AjaxResult supplierFlow(@PathVariable Long supplierId,
                                   @RequestParam(required = false) String beginDate,
                                   @RequestParam(required = false) String endDate)
    {
        return success(flowMapper.selectSupplierFlow(supplierId, beginDate, endDate));
    }
}
