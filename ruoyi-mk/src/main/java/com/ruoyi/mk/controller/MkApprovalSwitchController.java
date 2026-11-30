package com.ruoyi.mk.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.mk.domain.MkApprovalSwitch;
import com.ruoyi.mk.service.IMkApprovalSwitchService;

/**
 * 业务审批开关 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/approvalSwitch")
public class MkApprovalSwitchController extends BaseController
{
    @Autowired
    private IMkApprovalSwitchService mkApprovalSwitchService;

    /** 开关列表（不分页，共8项） */
    @PreAuthorize("@ss.hasPermi('marketing:switch:list')")
    @GetMapping("/list")
    public TableDataInfo list(MkApprovalSwitch sw)
    {
        startPage();
        List<MkApprovalSwitch> list = mkApprovalSwitchService.selectSwitchList(sw);
        return getDataTable(list);
    }

    /** 切换审批开/关 */
    @Log(title = "业务审批开关", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:switch:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody MkApprovalSwitch sw)
    {
        return toAjax(mkApprovalSwitchService.updateSwitch(sw));
    }
}
