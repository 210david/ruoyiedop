package com.ruoyi.wms.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.wms.domain.WmsInventory;
import com.ruoyi.wms.service.IWmsInventoryService;
import com.ruoyi.wms.service.impl.WmsInventoryAmountService;
import com.ruoyi.common.utils.SecurityUtils;
import jakarta.servlet.http.HttpServletResponse;

@RestController
@RequestMapping("/wms/inventory")
public class WmsInventoryController extends BaseController
{
    /** 库存金额查看权限（金额属敏感数据，与库存列表权限分离） */
    private static final String PERMI_AMOUNT = "wms:inventory:amount";

    @Autowired
    private IWmsInventoryService wmsInventoryService;

    @Autowired
    private WmsInventoryAmountService amountService;

    @PreAuthorize("@ss.hasPermi('wms:inventory:list')")
    @GetMapping("/list")
    public TableDataInfo list(WmsInventory inventory)
    {
        startPage();
        List<WmsInventory> list = wmsInventoryService.selectInventoryList(inventory);
        fillAmountIfPermitted(list);
        return getDataTable(list);
    }

    /**
     * 金额回填（仅 Web 端且具备金额权限时执行）
     *
     * <p>【为什么放在 Controller 而不是 Service】
     * selectInventoryList 同时被 OpenWmsController 与 MCP 服务账号复用。
     * 若在 Service 内回填金额，采购价/成本会顺着对外开放通道泄露。
     * 因此金额只在本 Web Controller 按权限点补填，对 OpenAPI 保持零暴露。</p>
     */
    private void fillAmountIfPermitted(List<WmsInventory> list)
    {
        if (SecurityUtils.hasPermi(PERMI_AMOUNT))
        {
            amountService.fillAmount(list);
        }
    }

    /** 按物料+仓库汇总查询（管理视角，展开可看批次明细） */
    @PreAuthorize("@ss.hasPermi('wms:inventory:list')")
    @GetMapping("/summary")
    public TableDataInfo summary(WmsInventory inventory)
    {
        startPage();
        List<com.ruoyi.wms.domain.WmsInventorySummary> list = wmsInventoryService.selectInventorySummaryList(inventory);
        return getDataTable(list);
    }

    @Log(title = "库存查询", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('wms:inventory:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, WmsInventory inventory)
    {
        List<WmsInventory> list = wmsInventoryService.selectInventoryList(inventory);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, inventory);
        // 导出与列表口径一致：有金额权限才带金额列
        fillAmountIfPermitted(list);
        ExcelUtil<WmsInventory> util = new ExcelUtil<>(WmsInventory.class);
        util.exportExcel(response, list, "库存数据");
    }

    @PreAuthorize("@ss.hasPermi('wms:inventory:query')")
    @GetMapping(value = "/{inventoryId}")
    public AjaxResult getInfo(@PathVariable("inventoryId") Long inventoryId)
    {
        WmsInventory inventory = wmsInventoryService.selectInventoryById(inventoryId);
        if (inventory != null)
        {
            fillAmountIfPermitted(java.util.Collections.singletonList(inventory));
        }
        return AjaxResult.success(inventory);
    }

    @Log(title = "库存查询", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('wms:inventory:remove')")
    @DeleteMapping("/{inventoryIds}")
    public AjaxResult remove(@PathVariable Long[] inventoryIds)
    {
        return toAjax(wmsInventoryService.deleteInventoryByIds(inventoryIds));
    }
}
