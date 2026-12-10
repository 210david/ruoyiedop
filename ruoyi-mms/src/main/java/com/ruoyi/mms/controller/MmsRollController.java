package com.ruoyi.mms.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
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
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.mms.domain.MmsRoll;
import com.ruoyi.mms.mapper.MmsDeviceMapper;
import com.ruoyi.mms.mapper.MmsWorkOrderMapper;
import com.ruoyi.mms.service.IMmsRollService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 称重打标-卷明细管理 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mms/roll")
public class MmsRollController extends BaseController
{
    @Autowired
    private IMmsRollService rollService;

    @Autowired
    private MmsDeviceMapper deviceMapper;

    @Autowired
    private MmsWorkOrderMapper workOrderMapper;

    /** 卷明细列表 */
    @PreAuthorize("@ss.hasPermi('mms:roll:list')")
    @GetMapping("/list")
    public TableDataInfo list(MmsRoll roll)
    {
        startPage();
        List<MmsRoll> list = rollService.selectRollList(roll);
        return getDataTable(list);
    }

    /** 卷明细导出 */
    @Log(title = "卷明细", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('mms:roll:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MmsRoll roll)
    {
        List<MmsRoll> list = rollService.selectRollList(roll);
        ExcelUtil<MmsRoll> util = new ExcelUtil<>(MmsRoll.class);
        util.exportExcel(response, list, "卷明细数据");
    }

    /** 卷明细详情（含追溯谱系跳转参数） */
    @PreAuthorize("@ss.hasPermi('mms:roll:query')")
    @GetMapping("/{code}")
    public AjaxResult getInfo(@PathVariable("code") String code)
    {
        return AjaxResult.success(rollService.selectRollByCode(code));
    }

    /** 补打（权限点 + 记录补打人，重新签发一次性授权） */
    @PreAuthorize("@ss.hasPermi('mms:roll:reprint')")
    @PostMapping("/reprint/{code}")
    public AjaxResult reprint(@PathVariable("code") String code)
    {
        return AjaxResult.success(rollService.reprint(code, SecurityUtils.getUsername()));
    }

    /** 作废（需权限+原因） */
    @PreAuthorize("@ss.hasPermi('mms:roll:void')")
    @PutMapping("/void")
    public AjaxResult voidRoll(@RequestBody MmsRoll roll)
    {
        return toAjax(rollService.voidRoll(roll.getId(), roll.getRemark(), SecurityUtils.getUsername()));
    }

    /** 不合格处置（复检/让步/返工/报废） */
    @PreAuthorize("@ss.hasPermi('mms:roll:dispose')")
    @PutMapping("/dispose")
    public AjaxResult dispose(@RequestBody MmsRoll roll)
    {
        return toAjax(rollService.dispose(roll));
    }

    /** 工位大屏（今日产量/合格率/异常） */
    @PreAuthorize("@ss.hasPermi('mms:roll:board')")
    @GetMapping("/board")
    public AjaxResult board(String deviceCode)
    {
        return AjaxResult.success(rollService.boardStats(deviceCode));
    }

    /** 工位大屏-设备下拉（仅返回称重工位） */
    @PreAuthorize("@ss.hasPermi('mms:roll:board')")
    @GetMapping("/devices")
    public AjaxResult devices()
    {
        return AjaxResult.success(deviceMapper.selectDeviceList(new com.ruoyi.mms.domain.MmsDevice()));
    }

    /** 工位改选工单审计记录（谁/何时/原工单→新工单），按工单查询 */
    @PreAuthorize("@ss.hasPermi('mms:roll:query')")
    @GetMapping("/audit")
    public AjaxResult audit(Long workOrderId)
    {
        if (workOrderId == null)
        {
            return AjaxResult.error("缺少workOrderId");
        }
        return AjaxResult.success(workOrderMapper.selectAuditLogByWorkOrderId(workOrderId));
    }
}
