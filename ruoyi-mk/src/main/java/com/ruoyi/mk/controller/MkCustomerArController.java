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
import com.ruoyi.mk.domain.vo.MkCustomerArBalanceVo;
import com.ruoyi.mk.service.IMkCustomerArService;

/**
 * 客户应收台账与收款流水统计（纯统计，收款登记见营销管理收款管理）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/customerAr")
public class MkCustomerArController extends BaseController
{
    @Autowired
    private IMkCustomerArService arService;

    /** 应收余额表（每客户：累计应收/已收/剩余应收，实时汇总，分页） */
    @PreAuthorize("@ss.hasPermi('mk:customerAr:list')")
    @GetMapping("/balance")
    public TableDataInfo balance(@RequestParam(required = false) String customerName,
                                 @RequestParam(required = false) String sortField,
                                 @RequestParam(required = false) String sortOrder)
    {
        startPage();
        List<Map<String, Object>> list = arService.balanceList(customerName, sortField, sortOrder);
        return getDataTable(list);
    }

    /** 客户应收明细（逐笔：应收/已收/未收/账龄） */
    @PreAuthorize("@ss.hasPermi('mk:customerAr:list')")
    @GetMapping("/detail/{customerId}")
    public AjaxResult detail(@PathVariable Long customerId)
    {
        return success(arService.detailByCustomer(customerId));
    }

    /** 收款流水（收款管理模块登记的收款记录） */
    @PreAuthorize("@ss.hasPermi('mk:customerAr:list')")
    @GetMapping("/payments")
    public AjaxResult payments(@RequestParam(required = false) Long customerId)
    {
        return success(arService.receiptList(customerId));
    }

    /** 导出客户应收汇总 Excel（勾选 customerIds 时仅导出勾选行） */
    @PreAuthorize("@ss.hasPermi('mk:customerAr:list')")
    @Log(title = "客户应收汇总", businessType = BusinessType.EXPORT)
    @PostMapping("/export")
    public void export(HttpServletResponse response, @RequestParam(required = false) String customerName,
            @RequestParam(required = false) String customerIds,
            @RequestParam(required = false) String sortField,
            @RequestParam(required = false) String sortOrder)
    {
        List<Map<String, Object>> rows = arService.balanceList(customerName, sortField, sortOrder);
        if (customerIds != null && !customerIds.isEmpty())
        {
            java.util.Set<String> idSet = new java.util.HashSet<>(java.util.Arrays.asList(customerIds.split(",")));
            rows = rows.stream().filter(r -> idSet.contains(String.valueOf(r.get("customerId")))).collect(java.util.stream.Collectors.toList());
        }
        List<MkCustomerArBalanceVo> list = new java.util.ArrayList<>(rows.size());
        for (Map<String, Object> row : rows)
        {
            MkCustomerArBalanceVo vo = new MkCustomerArBalanceVo();
            vo.setCustomerName(str(row.get("customerName")));
            vo.setTotalReceivable(toDecimal(row.get("totalReceivable")));
            vo.setTotalReceived(toDecimal(row.get("totalReceived")));
            vo.setBalance(toDecimal(row.get("balance")));
            list.add(vo);
        }
        ExcelUtil<MkCustomerArBalanceVo> util = new ExcelUtil<>(MkCustomerArBalanceVo.class);
        util.exportExcel(response, list, "客户应收汇总");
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
