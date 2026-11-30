package com.ruoyi.pms.controller;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.PageDomain;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.core.page.TableSupport;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.mk.mapper.MkBillFlowMapper;
import com.ruoyi.pms.domain.vo.PmsBillFlowVo;

/**
 * 采购经营流水报表（仅采购业务：采购订单/采购冲红）
 * 与营销管理-经营流水共用聚合查询，通过 scope=purchase 过滤单据来源。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/pms/billFlow")
public class PmsBillFlowController extends BaseController
{
    private static final String SCOPE_PURCHASE = "purchase";

    @Autowired
    private MkBillFlowMapper flowMapper;

    /** 采购经营流水总览 */
    @PreAuthorize("@ss.hasPermi('pms:billFlow:list')")
    @GetMapping("/list")
    public TableDataInfo list(@RequestParam(required = false) String beginDate,
                              @RequestParam(required = false) String endDate,
                              @RequestParam(required = false) String billType,
                              @RequestParam(required = false) String keyword,
                              @RequestParam(required = false) String goods,
                              @RequestParam(required = false) String redFilter,
                              @RequestParam(required = false) String sortField,
                              @RequestParam(required = false) String sortOrder)
    {
        // 不走 PageHelper：UNION 查询解析耗时过长，此处显式分页
        PageDomain pageDomain = TableSupport.buildPageRequest();
        Integer pageNum = pageDomain.getPageNum();
        Integer pageSize = pageDomain.getPageSize();
        int pn = (pageNum == null || pageNum < 1) ? 1 : pageNum;
        int ps = (pageSize == null || pageSize < 1) ? 10 : pageSize;

        Long total = flowMapper.selectFlowListCount(beginDate, endDate, billType, keyword, goods, redFilter, null, SCOPE_PURCHASE, null);
        List<Map<String, Object>> list = flowMapper.selectFlowList(beginDate, endDate, billType, keyword, goods,
                redFilter, null, SCOPE_PURCHASE, null, sortField, sortOrder, (pn - 1) * ps, ps);

        TableDataInfo dataTable = new TableDataInfo(list, total == null ? 0L : total);
        dataTable.setCode(com.ruoyi.common.constant.HttpStatus.SUCCESS);
        dataTable.setMsg("查询成功");
        return dataTable;
    }

    /** 采购经营流水导出 */
    @PreAuthorize("@ss.hasPermi('pms:billFlow:list')")
    @Log(title = "采购经营流水", businessType = BusinessType.EXPORT)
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
        List<Map<String, Object>> rows = flowMapper.selectFlowList(beginDate, endDate, billType, keyword, goods,
                redFilter, billNos, SCOPE_PURCHASE, null, sortField, sortOrder, null, null);
        List<PmsBillFlowVo> list = new ArrayList<>(rows.size());
        for (Map<String, Object> row : rows)
        {
            PmsBillFlowVo vo = new PmsBillFlowVo();
            vo.setBillDate(formatDate(row.get("billDate")));
            vo.setBillType(str(row.get("billType")));
            vo.setBillNo(str(row.get("billNo")));
            vo.setPartnerName(str(row.get("partnerName")));
            vo.setGoods(str(row.get("goods")));
            Object amount = row.get("amount");
            vo.setAmount(amount == null ? null : new BigDecimal(String.valueOf(amount)));
            vo.setOperName(str(row.get("operName")));
            list.add(vo);
        }
        ExcelUtil<PmsBillFlowVo> util = new ExcelUtil<>(PmsBillFlowVo.class);
        util.exportExcel(response, list, "采购经营流水");
    }

    /** 供应商对账单：期间流水 + 汇总 */
    @PreAuthorize("@ss.hasPermi('pms:billFlow:list')")
    @GetMapping("/supplier/{supplierId}")
    public AjaxResult supplierFlow(@PathVariable Long supplierId,
                                   @RequestParam(required = false) String beginDate,
                                   @RequestParam(required = false) String endDate)
    {
        List<Map<String, Object>> flow = flowMapper.selectFlowList(beginDate, endDate, null, null, null, null, null,
                SCOPE_PURCHASE, supplierId, null, null, 0, 500);

        BigDecimal purchaseAmount = BigDecimal.ZERO;
        BigDecimal returnAmount = BigDecimal.ZERO;
        BigDecimal reverseAmount = BigDecimal.ZERO;
        for (Map<String, Object> row : flow)
        {
            BigDecimal amount = toDecimal(row.get("amount"));
            if (amount.signum() < 0)
            {
                if ("reverse".equals(str(row.get("bizGroup"))))
                {
                    reverseAmount = reverseAmount.add(amount.abs());
                }
                else
                {
                    returnAmount = returnAmount.add(amount.abs());
                }
            }
            else
            {
                purchaseAmount = purchaseAmount.add(amount);
            }
        }
        Map<String, Object> summary = new HashMap<>();
        summary.put("purchaseAmount", purchaseAmount);
        summary.put("returnAmount", returnAmount);
        summary.put("reverseAmount", reverseAmount);
        summary.put("netAmount", purchaseAmount.subtract(returnAmount).subtract(reverseAmount));
        summary.put("billCount", flow.size());

        Map<String, Object> data = new HashMap<>();
        data.put("flow", flow);
        data.put("summary", summary);
        return success(data);
    }

    private static BigDecimal toDecimal(Object value)
    {
        if (value == null)
        {
            return BigDecimal.ZERO;
        }
        try
        {
            return new BigDecimal(String.valueOf(value));
        }
        catch (NumberFormatException e)
        {
            return BigDecimal.ZERO;
        }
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
}
