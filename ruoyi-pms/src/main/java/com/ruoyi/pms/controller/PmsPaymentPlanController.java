package com.ruoyi.pms.controller;

import java.util.List;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.pms.domain.PmsPaymentPlan;
import com.ruoyi.pms.domain.PmsPaymentRecord;
import com.ruoyi.pms.service.IPmsPaymentPlanService;
import com.ruoyi.pms.service.IPmsPaymentRecordService;

/**
 * 采购付款管理Controller（应付信息 + 实际付款登记）
 *
 * @author ruoyi
 * @date 2026-11-29
 */
@RestController
@RequestMapping("/pms/payment")
public class PmsPaymentPlanController extends BaseController
{
    @Autowired
    private IPmsPaymentPlanService pmsPaymentPlanService;

    @Autowired
    private IPmsPaymentRecordService pmsPaymentRecordService;

    // ==================== 应付信息 ====================

    /**
     * 查询应付信息列表
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:list')")
    @GetMapping("/list")
    public TableDataInfo list(PmsPaymentPlan paymentPlan)
    {
        startPage();
        List<PmsPaymentPlan> list = pmsPaymentPlanService.selectPaymentPlanList(paymentPlan);
        return getDataTable(list);
    }

    /**
     * 应付信息统计
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:list')")
    @GetMapping("/statistics")
    public AjaxResult statistics(PmsPaymentPlan paymentPlan)
    {
        return AjaxResult.success(pmsPaymentPlanService.selectPaymentStatistics(paymentPlan));
    }

    /**
     * 查询可生成应付的采购订单
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:add')")
    @GetMapping("/orderOptions")
    public TableDataInfo orderOptions(PmsPaymentPlan paymentPlan)
    {
        startPage();
        List<PmsPaymentPlan> list = pmsPaymentPlanService.selectPayableOrderOptions();
        return getDataTable(list);
    }

    /**
     * 导出应付信息列表
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, PmsPaymentPlan paymentPlan)
    {
        List<PmsPaymentPlan> list = pmsPaymentPlanService.selectPaymentPlanList(paymentPlan);
        ExcelUtil<PmsPaymentPlan> util = new ExcelUtil<PmsPaymentPlan>(PmsPaymentPlan.class);
        util.exportExcel(response, list, "应付信息");
    }

    /**
     * 获取应付信息详情（含付款记录）
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:query')")
    @GetMapping("/{planId}")
    public AjaxResult getInfo(@PathVariable("planId") Long planId)
    {
        return AjaxResult.success(pmsPaymentPlanService.selectPaymentPlanById(planId));
    }

    /**
     * 新增应付信息
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:add')")
    @PostMapping
    public AjaxResult add(@RequestBody PmsPaymentPlan paymentPlan)
    {
        paymentPlan.setCreateBy(getUsername());
        return toAjax(pmsPaymentPlanService.insertPaymentPlan(paymentPlan));
    }

    /**
     * 修改应付信息
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody PmsPaymentPlan paymentPlan)
    {
        paymentPlan.setUpdateBy(getUsername());
        return toAjax(pmsPaymentPlanService.updatePaymentPlan(paymentPlan));
    }

    /**
     * 删除应付信息
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:remove')")
    @DeleteMapping("/{planIds}")
    public AjaxResult remove(@PathVariable Long[] planIds)
    {
        return toAjax(pmsPaymentPlanService.deletePaymentPlanByIds(planIds));
    }

    // ==================== 实际付款登记 ====================

    /**
     * 查询付款记录列表
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:list')")
    @GetMapping("/record/list")
    public TableDataInfo recordList(PmsPaymentRecord record)
    {
        startPage();
        List<PmsPaymentRecord> list = pmsPaymentRecordService.selectPaymentRecordList(record);
        return getDataTable(list);
    }

    /**
     * 获取付款记录详情
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:query')")
    @GetMapping("/record/{recordId}")
    public AjaxResult recordInfo(@PathVariable("recordId") Long recordId)
    {
        return AjaxResult.success(pmsPaymentRecordService.selectPaymentRecordById(recordId));
    }

    /**
     * 付款登记
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:record')")
    @PostMapping("/record")
    public AjaxResult recordAdd(@RequestBody PmsPaymentRecord record)
    {
        return toAjax(pmsPaymentRecordService.insertPaymentRecord(record));
    }

    /**
     * 修改付款记录（仅待确认）
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:record')")
    @PutMapping("/record")
    public AjaxResult recordEdit(@RequestBody PmsPaymentRecord record)
    {
        return toAjax(pmsPaymentRecordService.updatePaymentRecord(record));
    }

    /**
     * 删除付款记录（仅待确认）
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:record')")
    @DeleteMapping("/record/{recordIds}")
    public AjaxResult recordRemove(@PathVariable Long[] recordIds)
    {
        return toAjax(pmsPaymentRecordService.deletePaymentRecordByIds(recordIds));
    }

    /**
     * 确认付款记录（confirmStatus：1=确认 2=驳回）
     */
    @PreAuthorize("@ss.hasPermi('pms:payment:confirm')")
    @PutMapping("/record/confirm")
    public AjaxResult recordConfirm(@RequestParam Long recordId,
                                    @RequestParam String confirmStatus,
                                    @RequestParam(required = false) String remark)
    {
        return toAjax(pmsPaymentRecordService.confirmPaymentRecord(recordId, confirmStatus, remark));
    }
}
