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
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.core.page.PageDomain;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.core.page.TableSupport;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.mk.domain.vo.MkBillFlowVo;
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
    public com.ruoyi.common.core.page.TableDataInfo list(@RequestParam(required = false) String beginDate,
                           @RequestParam(required = false) String endDate,
                           @RequestParam(required = false) String billType,
                           @RequestParam(required = false) String keyword,
                           @RequestParam(required = false) String goods,
                           @RequestParam(required = false) String redFilter,
                           @RequestParam(required = false) String sortField,
                           @RequestParam(required = false) String sortOrder)
    {
        // 不走 PageHelper：该 UNION 查询会被 PageHelper 用 JSqlParser 解析（实测 8s+ 导致前端超时），此处显式分页
        PageDomain pageDomain = TableSupport.buildPageRequest();
        Integer pageNum = pageDomain.getPageNum();
        Integer pageSize = pageDomain.getPageSize();
        int pn = (pageNum == null || pageNum < 1) ? 1 : pageNum;
        int ps = (pageSize == null || pageSize < 1) ? 10 : pageSize;

        Long total = flowMapper.selectFlowListCount(beginDate, endDate, billType, keyword, goods, redFilter, null, "sale", null);
        List<Map<String, Object>> list = flowMapper.selectFlowList(beginDate, endDate, billType, keyword, goods,
                redFilter, null, "sale", null, sortField, sortOrder, (pn - 1) * ps, ps);

        TableDataInfo dataTable = new TableDataInfo(list, total == null ? 0L : total);
        dataTable.setCode(com.ruoyi.common.constant.HttpStatus.SUCCESS);
        dataTable.setMsg("查询成功");
        return dataTable;
    }

    /** 第一层导出：经营流水 Excel */
    @PreAuthorize("@ss.hasPermi('mk:billFlow:list')")
    @Log(title = "经营流水", businessType = BusinessType.EXPORT)
    @PostMapping("/export")
    public void export(HttpServletResponse response,
                       @RequestParam(required = false) String beginDate,
                       @RequestParam(required = false) String endDate,
                       @RequestParam(required = false) String billType,
                       @RequestParam(required = false) String keyword,
                       @RequestParam(required = false) String goods,
                       @RequestParam(required = false) String billNos,
                       @RequestParam(required = false) String redFilter,
                       @RequestParam(required = false) String sortField,
                       @RequestParam(required = false) String sortOrder)
    {
        List<Map<String, Object>> rows = flowMapper.selectFlowList(beginDate, endDate, billType, keyword, goods, redFilter, billNos, "sale", null, sortField, sortOrder, null, null);
        List<MkBillFlowVo> list = new java.util.ArrayList<>(rows.size());
        for (Map<String, Object> row : rows)
        {
            MkBillFlowVo vo = new MkBillFlowVo();
            vo.setBillDate(formatDate(row.get("billDate")));
            vo.setBillType(str(row.get("billType")));
            vo.setBillNo(str(row.get("billNo")));
            vo.setPartnerName(str(row.get("partnerName")));
            vo.setGoods(str(row.get("goods")));
            Object amount = row.get("amount");
            vo.setAmount(amount == null ? null : new java.math.BigDecimal(String.valueOf(amount)));
            vo.setOperName(str(row.get("operName")));
            list.add(vo);
        }
        ExcelUtil<MkBillFlowVo> util = new ExcelUtil<>(MkBillFlowVo.class);
        util.exportExcel(response, list, "经营流水");
    }

    private static String str(Object value)
    {
        return value == null ? "" : String.valueOf(value);
    }

    private static String formatDate(Object value)
    {
        if (value == null)
        {
            return "";
        }
        if (value instanceof java.util.Date)
        {
            return new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format((java.util.Date) value);
        }
        String text = String.valueOf(value).replace('T', ' ');
        return text.length() > 19 ? text.substring(0, 19) : text;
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
