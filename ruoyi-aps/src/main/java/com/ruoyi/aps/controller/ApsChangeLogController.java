package com.ruoyi.aps.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.aps.domain.ApsChangeLog;
import com.ruoyi.aps.mapper.ApsChangeLogMapper;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 计划变更记录 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/aps/change")
public class ApsChangeLogController extends BaseController
{
    @Autowired
    private ApsChangeLogMapper changeLogMapper;

    /**
     * 查询变更记录列表（分页）
     */
    @PreAuthorize("@ss.hasPermi('aps:change:list')")
    @GetMapping("/list")
    public TableDataInfo list(ApsChangeLog change)
    {
        startPage();
        List<ApsChangeLog> list = changeLogMapper.selectChangeList(change);
        return getDataTable(list);
    }

    /**
     * 导出变更记录
     */
    @Log(title = "计划变更记录", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('aps:change:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, ApsChangeLog change)
    {
        List<ApsChangeLog> list = changeLogMapper.selectChangeList(change);
        ExcelUtil<ApsChangeLog> util = new ExcelUtil<>(ApsChangeLog.class);
        util.exportExcel(response, list, "计划变更记录");
    }
}
