package com.ruoyi.pms.controller;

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
 * 采购业务审批开关 Controller
 *
 * 复用营销模块的审批开关体系（sys_approval_switch + IMkApprovalSwitchService），
 * 仅按 switch_group=采购管理 过滤展示，切换操作与营销模块共用同一缓存清理机制。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/pms/approvalSwitch")
public class PmsApprovalSwitchController extends BaseController
{
    /** 采购模块开关分组 */
    private static final String SWITCH_GROUP_PMS = "采购管理";

    @Autowired
    private IMkApprovalSwitchService mkApprovalSwitchService;

    /** 采购模块开关列表（不分页） */
    @PreAuthorize("@ss.hasPermi('pms:switch:list')")
    @GetMapping("/list")
    public TableDataInfo list(MkApprovalSwitch sw)
    {
        // 页面只展示采购管理分组（不覆盖营销等其它分组的开关）
        sw.setSwitchGroup(SWITCH_GROUP_PMS);
        startPage();
        List<MkApprovalSwitch> list = mkApprovalSwitchService.selectSwitchList(sw);
        return getDataTable(list);
    }

    /** 切换审批开/关 */
    @Log(title = "采购审批开关", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pms:switch:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody MkApprovalSwitch sw)
    {
        return toAjax(mkApprovalSwitchService.updateSwitch(sw));
    }
}
