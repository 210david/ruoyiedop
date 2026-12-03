package com.ruoyi.flowable.controller;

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
import com.ruoyi.flowable.service.FlowRecycleBinService;

/**
 * 流程实例回收站 Controller
 *
 * 流程监控删除的流程实例在此归档、恢复与彻底删除，
 * 归属「系统管理 - 系统回收站」的流程页签，权限复用 system:recycleBin:*。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/system/recycleBin/flow")
public class FlowRecycleBinController extends BaseController
{
    @Autowired
    private FlowRecycleBinService flowRecycleBinService;

    /**
     * 流程回收站列表（分页 + 关键字）
     */
    @PreAuthorize("@ss.hasPermi('system:recycleBin:list')")
    @GetMapping("/list")
    public AjaxResult list(@RequestParam(required = false) String keyword,
            @RequestParam(defaultValue = "1") int pageNum,
            @RequestParam(defaultValue = "10") int pageSize)
    {
        return success(flowRecycleBinService.list(keyword, pageNum, pageSize));
    }

    /**
     * 回收站记录详情（含快照各表行数摘要）
     */
    @PreAuthorize("@ss.hasPermi('system:recycleBin:query')")
    @GetMapping("/detail/{recycleId}")
    public AjaxResult detail(@PathVariable("recycleId") long recycleId)
    {
        return success(flowRecycleBinService.detail(recycleId));
    }

    /**
     * 恢复流程实例（按快照回插 Flowable 历史表）
     */
    @Log(title = "流程回收站", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('system:recycleBin:restore')")
    @PostMapping("/restore")
    public AjaxResult restore(@RequestBody Map<String, Object> body)
    {
        List<Number> ids = castIds(body.get("recycleIds"));
        int rows = 0;
        for (Number id : ids)
        {
            rows += flowRecycleBinService.restore(id.longValue(), getUsername());
        }
        return toAjax(rows > 0 ? rows : 0);
    }

    /**
     * 彻底删除快照记录（物理 DELETE，不可恢复）
     */
    @Log(title = "流程回收站", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('system:recycleBin:purge')")
    @DeleteMapping("/purge")
    public AjaxResult purge(@RequestBody Map<String, Object> body)
    {
        List<Number> ids = castIds(body.get("recycleIds"));
        return toAjax(flowRecycleBinService.purge(toLongs(ids)));
    }

    @SuppressWarnings("unchecked")
    private List<Number> castIds(Object obj)
    {
        if (!(obj instanceof List) || ((List<Object>) obj).isEmpty())
        {
            throw new com.ruoyi.common.exception.ServiceException("请选择要操作的数据");
        }
        return (List<Number>) obj;
    }

    private List<Long> toLongs(List<Number> ids)
    {
        List<Long> result = new java.util.ArrayList<>();
        for (Number id : ids)
        {
            result.add(id.longValue());
        }
        return result;
    }
}
