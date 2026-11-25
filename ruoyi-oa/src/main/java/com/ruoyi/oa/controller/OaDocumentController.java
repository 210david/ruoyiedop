package com.ruoyi.oa.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.oa.domain.OaDocument;
import com.ruoyi.oa.service.IOaDocumentService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 文档管理
 */
@RestController
@RequestMapping("/oa/document")
public class OaDocumentController extends BaseController
{
    @Autowired
    private IOaDocumentService oaDocumentService;

    @PreAuthorize("@ss.hasPermi('oa:doc:list')")
    @GetMapping("/list")
    public TableDataInfo list(OaDocument oaDocument)
    {
        startPage();
        List<OaDocument> list = oaDocumentService.selectOaDocumentList(oaDocument);
        return getDataTable(list);
    }

    @Log(title = "文档管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('oa:doc:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, OaDocument oaDocument)
    {
        List<OaDocument> list = oaDocumentService.selectOaDocumentList(oaDocument);
        ExcelUtil<OaDocument> util = new ExcelUtil<>(OaDocument.class);
        util.exportExcel(response, list, "文档台账");
    }

    @Log(title = "文档管理", businessType = BusinessType.IMPORT)
    @PreAuthorize("@ss.hasPermi('oa:doc:import')")
    @PostMapping("/importData")
    public AjaxResult importData(MultipartFile file, boolean updateSupport) throws Exception
    {
        ExcelUtil<OaDocument> util = new ExcelUtil<>(OaDocument.class);
        List<OaDocument> docList = util.importExcel(file.getInputStream());
        return oaDocumentService.importDocument(docList, updateSupport, getUsername());
    }

    @PostMapping("/importTemplate")
    public void importTemplate(HttpServletResponse response)
    {
        ExcelUtil<OaDocument> util = new ExcelUtil<>(OaDocument.class);
        util.importTemplateExcel(response, "文档台账");
    }

    @PreAuthorize("@ss.hasPermi('oa:doc:query')")
    @GetMapping(value = "/{docId}")
    public AjaxResult getInfo(@PathVariable("docId") Long docId)
    {
        return AjaxResult.success(oaDocumentService.selectOaDocumentById(docId));
    }

    @PreAuthorize("@ss.hasPermi('oa:doc:add')")
    @Log(title = "文档管理", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody OaDocument oaDocument)
    {
        oaDocument.setCreateBy(getUsername());
        return toAjax(oaDocumentService.insertOaDocument(oaDocument));
    }

    @PreAuthorize("@ss.hasPermi('oa:doc:edit')")
    @Log(title = "文档管理", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody OaDocument oaDocument)
    {
        oaDocument.setUpdateBy(getUsername());
        return toAjax(oaDocumentService.updateOaDocument(oaDocument));
    }

    @PreAuthorize("@ss.hasPermi('oa:doc:remove')")
    @Log(title = "文档管理", businessType = BusinessType.DELETE)
    @DeleteMapping("/{docIds}")
    public AjaxResult remove(@PathVariable Long[] docIds)
    {
        return toAjax(oaDocumentService.deleteOaDocumentByIds(docIds));
    }
}
