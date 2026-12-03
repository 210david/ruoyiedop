package com.ruoyi.web.controller.system;

import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.system.service.recycle.ISysRecycleBinService;

/**
 * 数据回收站管理
 *
 * 汇总各业务模块的软删除数据（del_flag='2'），供管理员查询、恢复或彻底删除。
 * 可操作的表由后端 RecycleBinRegistry 白名单静态注册，动态表名不接受前端任意传入。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/system/recycleBin")
public class SysRecycleBinController extends BaseController
{
    @Autowired
    private ISysRecycleBinService recycleBinService;

    /**
     * 回收站概览：各业务表已删除数据量
     */
    @PreAuthorize("@ss.hasPermi('system:recycleBin:list')")
    @GetMapping("/overview")
    public AjaxResult overview()
    {
        return success(recycleBinService.overview());
    }

    /**
     * 查询某表回收站数据（分页）
     *
     * @param tableName 表名
     * @param keyword   关键字（可空）
     */
    @PreAuthorize("@ss.hasPermi('system:recycleBin:list')")
    @GetMapping("/list")
    public AjaxResult list(@RequestParam String tableName,
                           @RequestParam(required = false) String keyword,
                           @RequestParam(defaultValue = "1") int pageNum,
                           @RequestParam(defaultValue = "10") int pageSize)
    {
        return success(recycleBinService.listRows(tableName, keyword, pageNum, pageSize));
    }

    /**
     * 记录详情（含全部列）
     */
    @PreAuthorize("@ss.hasPermi('system:recycleBin:query')")
    @GetMapping("/detail")
    public AjaxResult detail(@RequestParam String tableName, @RequestParam String id)
    {
        return success(recycleBinService.detail(tableName, id));
    }

    /**
     * 恢复记录（del_flag 置回 '0'）
     */
    @PreAuthorize("@ss.hasPermi('system:recycleBin:restore')")
    @Log(title = "数据回收站", businessType = BusinessType.UPDATE)
    @PostMapping("/restore")
    public AjaxResult restore(@RequestBody Map<String, Object> body)
    {
        String tableName = (String) body.get("tableName");
        @SuppressWarnings("unchecked")
        List<String> ids = (List<String>) body.get("ids");
        int rows = recycleBinService.restore(tableName, ids, getUsername());
        return toAjax(rows);
    }

    /**
     * 彻底删除记录（物理 DELETE，不可恢复）
     */
    @PreAuthorize("@ss.hasPermi('system:recycleBin:purge')")
    @Log(title = "数据回收站", businessType = BusinessType.DELETE)
    @DeleteMapping("/purge")
    public AjaxResult purge(@RequestBody Map<String, Object> body)
    {
        String tableName = (String) body.get("tableName");
        @SuppressWarnings("unchecked")
        List<String> ids = (List<String>) body.get("ids");
        int rows = recycleBinService.purge(tableName, ids);
        return toAjax(rows);
    }
}
