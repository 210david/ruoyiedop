package com.ruoyi.mms.controller;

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
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.mms.domain.MmsLabelTemplate;
import com.ruoyi.mms.mapper.MmsLabelTemplateMapper;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 标签模板管理 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mms/labelTemplate")
public class MmsLabelTemplateController extends BaseController
{
    @Autowired
    private MmsLabelTemplateMapper templateMapper;

    @PreAuthorize("@ss.hasPermi('mms:labelTemplate:list')")
    @GetMapping("/list")
    public TableDataInfo list(MmsLabelTemplate template)
    {
        startPage();
        List<MmsLabelTemplate> list = templateMapper.selectTemplateList(template);
        return getDataTable(list);
    }

    /** 导出标签模板 */
    @Log(title = "标签模板", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('mms:labelTemplate:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MmsLabelTemplate template)
    {
        List<MmsLabelTemplate> list = templateMapper.selectTemplateList(template);
        ExcelUtil<MmsLabelTemplate> util = new ExcelUtil<>(MmsLabelTemplate.class);
        util.exportExcel(response, list, "标签模板数据");
    }

    @PreAuthorize("@ss.hasPermi('mms:labelTemplate:query')")
    @GetMapping("/{id}")
    public AjaxResult getInfo(@PathVariable("id") Long id)
    {
        return AjaxResult.success(templateMapper.selectTemplateById(id));
    }

    @PreAuthorize("@ss.hasPermi('mms:labelTemplate:add')")
    @PostMapping
    public AjaxResult add(@RequestBody MmsLabelTemplate template)
    {
        MmsLabelTemplate latest = templateMapper.selectLatestByCode(template.getTemplateCode());
        template.setVersion(latest != null && latest.getVersion() != null ? latest.getVersion() + 1 : 1);
        template.setCreateBy(SecurityUtils.getUsername());
        template.setDelFlag("0");
        return toAjax(templateMapper.insertTemplate(template));
    }

    @PreAuthorize("@ss.hasPermi('mms:labelTemplate:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody MmsLabelTemplate template)
    {
        template.setUpdateBy(SecurityUtils.getUsername());
        return toAjax(templateMapper.updateTemplate(template));
    }

    @PreAuthorize("@ss.hasPermi('mms:labelTemplate:remove')")
    @DeleteMapping("/{ids}")
    public AjaxResult remove(@PathVariable Long[] ids)
    {
        return toAjax(templateMapper.deleteTemplateByIds(ids));
    }
}
