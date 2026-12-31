package com.ruoyi.pdm.controller;

import java.util.List;
import java.util.Map;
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
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.pdm.domain.PdmCraftParamTemplate;
import com.ruoyi.pdm.domain.PdmCraftRouting;
import com.ruoyi.pdm.service.IPdmCraftRoutingService;

/**
 * 工艺路线/参数模板/工艺知识库 Controller
 *
 * 方案依据：《研发管理（工艺设计）模块开发功能方案》3.1/3.3/3.4
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/pdm/craftRouting")
public class PdmCraftRoutingController extends BaseController
{
    @Autowired
    private IPdmCraftRoutingService routingService;

    // ===== 工艺路线 =====

    @PreAuthorize("@ss.hasPermi('pdm:routing:list')")
    @GetMapping("/list")
    public TableDataInfo list(PdmCraftRouting routing)
    {
        startPage();
        return getDataTable(routingService.selectRoutingList(routing));
    }

    @PreAuthorize("@ss.hasPermi('pdm:routing:export')")
    @PostMapping("/export")
    public void export(jakarta.servlet.http.HttpServletResponse response, PdmCraftRouting routing)
    {
        List<PdmCraftRouting> list = routingService.selectRoutingList(routing);
        com.ruoyi.common.utils.poi.ExcelUtil<PdmCraftRouting> util = new com.ruoyi.common.utils.poi.ExcelUtil<>(PdmCraftRouting.class);
        util.exportExcel(response, list, "工艺路线数据");
    }

    @PreAuthorize("@ss.hasPermi('pdm:routing:query')")
    @GetMapping(value = "/{routingId}")
    public AjaxResult getInfo(@PathVariable("routingId") Long routingId)
    {
        return success(routingService.selectRoutingById(routingId));
    }

    @PreAuthorize("@ss.hasPermi('pdm:routing:add')")
    @PostMapping
    public AjaxResult add(@RequestBody PdmCraftRouting routing)
    {
        return toAjax(routingService.insertRouting(routing));
    }

    @PreAuthorize("@ss.hasPermi('pdm:routing:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody PdmCraftRouting routing)
    {
        return toAjax(routingService.updateRouting(routing));
    }

    @PreAuthorize("@ss.hasPermi('pdm:routing:remove')")
    @DeleteMapping("/{routingIds}")
    public AjaxResult remove(@PathVariable Long[] routingIds)
    {
        return toAjax(routingService.deleteRoutingByIds(routingIds));
    }

    @PreAuthorize("@ss.hasPermi('pdm:routing:publish')")
    @PutMapping("/publish/{routingId}")
    public AjaxResult publish(@PathVariable("routingId") Long routingId)
    {
        return toAjax(routingService.publishRouting(routingId));
    }

    // ===== 参数模板 =====

    @PreAuthorize("@ss.hasPermi('pdm:ptpl:list')")
    @GetMapping("/template/list")
    public TableDataInfo templateList(PdmCraftParamTemplate template)
    {
        startPage();
        return getDataTable(routingService.selectTemplateList(template));
    }

    @PreAuthorize("@ss.hasPermi('pdm:ptpl:query')")
    @GetMapping("/template/{templateId}")
    public AjaxResult templateInfo(@PathVariable("templateId") Long templateId)
    {
        return success(routingService.selectTemplateById(templateId));
    }

    @PreAuthorize("@ss.hasPermi('pdm:ptpl:add')")
    @PostMapping("/template")
    public AjaxResult templateAdd(@RequestBody PdmCraftParamTemplate template)
    {
        return toAjax(routingService.insertTemplate(template));
    }

    @PreAuthorize("@ss.hasPermi('pdm:ptpl:edit')")
    @PutMapping("/template")
    public AjaxResult templateEdit(@RequestBody PdmCraftParamTemplate template)
    {
        return toAjax(routingService.updateTemplate(template));
    }

    @PreAuthorize("@ss.hasPermi('pdm:ptpl:remove')")
    @DeleteMapping("/template/{templateIds}")
    public AjaxResult templateRemove(@PathVariable Long[] templateIds)
    {
        return toAjax(routingService.deleteTemplateByIds(templateIds));
    }

    // ===== 工艺知识库 =====

    /**
     * 复制历史工艺为新草稿（知识库沉淀：参考成熟工艺快速编制）
     */
    @PreAuthorize("@ss.hasPermi('pdm:knowledge:copy')")
    @PostMapping("/copyCraft/{sourceCraftId}")
    public AjaxResult copyCraft(@PathVariable("sourceCraftId") Long sourceCraftId,
            @RequestBody(required = false) Map<String, String> params)
    {
        String newCraftName = params == null ? null : params.get("newCraftName");
        Long newId = routingService.copyCraftAsDraft(sourceCraftId, newCraftName, SecurityUtils.getUsername());
        return success(newId);
    }

    /**
     * 工艺方案对比（两份工艺档案参数对照）
     */
    @PreAuthorize("@ss.hasPermi('pdm:knowledge:query')")
    @GetMapping("/compare")
    public AjaxResult compare(Long craftIdA, Long craftIdB)
    {
        return success(routingService.compareCraft(craftIdA, craftIdB));
    }
}
