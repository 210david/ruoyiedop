package com.ruoyi.mk.controller;

import java.util.List;
import java.util.Map;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.mk.domain.vo.MkSupplierApBalanceVo;
import com.ruoyi.mk.service.IMkSupplierApService;

/**
 * 供应商应付台账与付款流水统计（纯统计，付款登记已移至采购付款管理）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/supplierAp")
public class MkSupplierApController extends BaseController
{
    @Autowired
    private IMkSupplierApService apService;

    /** 应付余额表（每供应商：累计应付/已付/余额，实时汇总，分页） */
    @PreAuthorize("@ss.hasPermi('mk:supplierAp:list')")
    @GetMapping("/balance")
    public TableDataInfo balance(@RequestParam(required = false) String supplierName,
                                 @RequestParam(required = false) String sortField,
                                 @RequestParam(required = false) String sortOrder)
    {
        startPage();
        List<Map<String, Object>> list = apService.balanceList(supplierName, sortField, sortOrder);
        return getDataTable(list);
    }

    /** 供应商应付明细（逐笔：金额/已付/未付/账龄） */
    @PreAuthorize("@ss.hasPermi('mk:supplierAp:list')")
    @GetMapping("/detail/{supplierId}")
    public AjaxResult detail(@PathVariable Long supplierId)
    {
        return success(apService.detailBySupplier(supplierId));
    }

    /** 付款流水（付款管理模块登记的付款记录） */
    @PreAuthorize("@ss.hasPermi('mk:supplierAp:list')")
    @GetMapping("/payments")
    public AjaxResult payments(@RequestParam(required = false) Long supplierId)
    {
        return success(apService.paymentList(supplierId));
    }

    /** 导出供应商应付汇总 Excel（勾选 supplierIds 时仅导出勾选行） */
    @PreAuthorize("@ss.hasPermi('mk:supplierAp:list')")
    @Log(title = "供应商应付汇总", businessType = BusinessType.EXPORT)
    @PostMapping("/export")
    public void export(HttpServletResponse response, @RequestParam(required = false) String supplierName,
            @RequestParam(required = false) String supplierIds,
            @RequestParam(required = false) String sortField,
            @RequestParam(required = false) String sortOrder)
    {
        List<Map<String, Object>> rows = apService.balanceList(supplierName, sortField, sortOrder);
        if (supplierIds != null && !supplierIds.isEmpty())
        {
            java.util.Set<String> idSet = new java.util.HashSet<>(java.util.Arrays.asList(supplierIds.split(",")));
            rows = rows.stream().filter(r -> idSet.contains(String.valueOf(r.get("supplierId")))).collect(java.util.stream.Collectors.toList());
        }
        List<MkSupplierApBalanceVo> list = new java.util.ArrayList<>(rows.size());
        for (Map<String, Object> row : rows)
        {
            MkSupplierApBalanceVo vo = new MkSupplierApBalanceVo();
            vo.setSupplierName(str(row.get("supplierName")));
            vo.setTotalPayable(toDecimal(row.get("totalPayable")));
            vo.setTotalPaid(toDecimal(row.get("totalPaid")));
            vo.setBalance(toDecimal(row.get("balance")));
            list.add(vo);
        }
        ExcelUtil<MkSupplierApBalanceVo> util = new ExcelUtil<>(MkSupplierApBalanceVo.class);
        util.exportExcel(response, list, "供应商应付汇总");
    }

    private static String str(Object value)
    {
        return value == null ? "" : String.valueOf(value);
    }

    private static java.math.BigDecimal toDecimal(Object value)
    {
        return value == null ? java.math.BigDecimal.ZERO : new java.math.BigDecimal(String.valueOf(value));
    }
}
