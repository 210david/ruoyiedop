package com.ruoyi.aps.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.aps.domain.ApsWorkOrder;
import com.ruoyi.aps.domain.ApsWoProgress;
import com.ruoyi.aps.service.IApsWorkOrderService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 生产工单 Controller（APS）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/aps/wo")
public class ApsWorkOrderController extends BaseController
{
    @Autowired
    private IApsWorkOrderService woService;

    /**
     * 查询生产工单列表（分页）
     */
    @PreAuthorize("@ss.hasPermi('aps:wo:list')")
    @GetMapping("/list")
    public TableDataInfo list(ApsWorkOrder wo)
    {
        startPage();
        List<ApsWorkOrder> list = woService.selectWoList(wo);
        return getDataTable(list);
    }

    /**
     * 导出生产工单
     */
    @Log(title = "生产工单", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('aps:wo:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, ApsWorkOrder wo)
    {
        List<ApsWorkOrder> list = woService.selectWoList(wo);
        ExcelUtil<ApsWorkOrder> util = new ExcelUtil<>(ApsWorkOrder.class);
        util.exportExcel(response, list, "生产工单数据");
    }

    /**
     * 获取工单详情
     */
    @PreAuthorize("@ss.hasPermi('aps:wo:query')")
    @GetMapping(value = "/{woId}")
    public AjaxResult getInfo(@PathVariable("woId") Long woId)
    {
        return success(woService.selectWoById(woId));
    }

    /**
     * 订单生产跟踪（按订单号汇总工单与进度；销售岗位出口订单查询入口）
     */
    @PreAuthorize("@ss.hasPermi('aps:wo:query')")
    @GetMapping(value = "/track/{orderNo}")
    public AjaxResult track(@PathVariable("orderNo") String orderNo)
    {
        return success(woService.trackByOrderNo(orderNo));
    }

    /**
     * 修改工单（已开工/完工/关闭/作废不允许修改）
     */
    @Log(title = "生产工单", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('aps:wo:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody ApsWorkOrder wo)
    {
        return toAjax(woService.updateWo(wo));
    }

    /**
     * 工单关闭
     */
    @Log(title = "工单关闭", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('aps:wo:close')")
    @PutMapping("/close/{woId}")
    public AjaxResult close(@PathVariable("woId") Long woId, @RequestBody(required = false) ApsWorkOrder params)
    {
        String reason = params != null ? params.getReason() : null;
        return toAjax(woService.closeWo(woId, reason));
    }

    /**
     * 工单作废（仅未开工）
     */
    @Log(title = "工单作废", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('aps:wo:void')")
    @PutMapping("/void/{woId}")
    public AjaxResult voidWo(@PathVariable("woId") Long woId, @RequestBody(required = false) ApsWorkOrder params)
    {
        String reason = params != null ? params.getReason() : null;
        return toAjax(woService.voidWo(woId, reason));
    }

    /**
     * 删除工单（软删除，仅未开工）
     */
    @Log(title = "生产工单", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('aps:wo:remove')")
    @DeleteMapping("/{woIds}")
    public AjaxResult remove(@PathVariable Long[] woIds)
    {
        return toAjax(woService.deleteWoByIds(woIds));
    }

    /**
     * 手工报工（进度回传统一入口；开放接口走 OpenApsController）
     */
    @Log(title = "工单报工", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('aps:wo:edit')")
    @PostMapping("/report")
    public AjaxResult report(@RequestBody ApsWoProgress progress)
    {
        progress.setSource("manual");
        return toAjax(woService.reportProgress(progress));
    }

    /**
     * 工单进度记录
     */
    @PreAuthorize("@ss.hasPermi('aps:wo:query')")
    @GetMapping(value = "/progress/{woId}")
    public AjaxResult progress(@PathVariable("woId") Long woId)
    {
        return success(woService.selectProgressByWoId(woId));
    }

    /**
     * 工序进度汇总
     */
    @PreAuthorize("@ss.hasPermi('aps:board:query')")
    @GetMapping(value = "/processProgress/{woId}")
    public AjaxResult processProgress(@PathVariable("woId") Long woId)
    {
        return success(woService.selectProcessProgress(woId));
    }
}
