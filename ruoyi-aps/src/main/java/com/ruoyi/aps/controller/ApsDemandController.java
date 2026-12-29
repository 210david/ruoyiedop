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
import com.ruoyi.aps.domain.ApsDemand;
import com.ruoyi.aps.service.IApsDemandService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 待排产需求 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/aps/demand")
public class ApsDemandController extends BaseController
{
    @Autowired
    private IApsDemandService demandService;

    /**
     * 查询待排产需求列表（分页）
     */
    @PreAuthorize("@ss.hasPermi('aps:demand:list')")
    @GetMapping("/list")
    public TableDataInfo list(ApsDemand demand)
    {
        startPage();
        List<ApsDemand> list = demandService.selectDemandList(demand);
        return getDataTable(list);
    }

    /**
     * 导出待排产需求
     */
    @Log(title = "待排产需求", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('aps:demand:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, ApsDemand demand)
    {
        List<ApsDemand> list = demandService.selectDemandList(demand);
        ExcelUtil<ApsDemand> util = new ExcelUtil<>(ApsDemand.class);
        util.exportExcel(response, list, "待排产需求数据");
    }

    /**
     * 获取需求详情
     */
    @PreAuthorize("@ss.hasPermi('aps:demand:query')")
    @GetMapping(value = "/{demandId}")
    public AjaxResult getInfo(@PathVariable("demandId") Long demandId)
    {
        return success(demandService.selectDemandById(demandId));
    }

    /**
     * 从营销销售订单同步待排产需求
     */
    @Log(title = "需求同步", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('aps:demand:sync')")
    @PostMapping("/sync")
    public AjaxResult sync()
    {
        return success(demandService.syncFromSaleOrders());
    }

    /**
     * 手工新增需求
     */
    @Log(title = "待排产需求", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('aps:demand:add')")
    @PostMapping
    public AjaxResult add(@RequestBody ApsDemand demand)
    {
        return toAjax(demandService.insertDemand(demand));
    }

    /**
     * 修改需求
     */
    @Log(title = "待排产需求", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('aps:demand:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody ApsDemand demand)
    {
        return toAjax(demandService.updateDemand(demand));
    }

    /**
     * 删除需求（已转计划不允许删除）
     */
    @Log(title = "待排产需求", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('aps:demand:remove')")
    @DeleteMapping("/{demandIds}")
    public AjaxResult remove(@PathVariable Long[] demandIds)
    {
        return toAjax(demandService.deleteDemandByIds(demandIds));
    }
}
