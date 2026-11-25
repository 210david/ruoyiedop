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
import com.ruoyi.oa.domain.OaBook;
import com.ruoyi.oa.service.IOaBookService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 图书管理
 */
@RestController
@RequestMapping("/oa/book")
public class OaBookController extends BaseController
{
    @Autowired
    private IOaBookService oaBookService;

    @PreAuthorize("@ss.hasPermi('oa:book:list')")
    @GetMapping("/list")
    public TableDataInfo list(OaBook oaBook)
    {
        startPage();
        List<OaBook> list = oaBookService.selectOaBookList(oaBook);
        return getDataTable(list);
    }

    @Log(title = "图书管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('oa:book:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, OaBook oaBook)
    {
        List<OaBook> list = oaBookService.selectOaBookList(oaBook);
        ExcelUtil<OaBook> util = new ExcelUtil<>(OaBook.class);
        util.exportExcel(response, list, "图书台账");
    }

    @Log(title = "图书管理", businessType = BusinessType.IMPORT)
    @PreAuthorize("@ss.hasPermi('oa:book:import')")
    @PostMapping("/importData")
    public AjaxResult importData(MultipartFile file, boolean updateSupport) throws Exception
    {
        ExcelUtil<OaBook> util = new ExcelUtil<>(OaBook.class);
        List<OaBook> bookList = util.importExcel(file.getInputStream());
        return oaBookService.importBook(bookList, updateSupport, getUsername());
    }

    @PostMapping("/importTemplate")
    public void importTemplate(HttpServletResponse response)
    {
        ExcelUtil<OaBook> util = new ExcelUtil<>(OaBook.class);
        util.importTemplateExcel(response, "图书台账");
    }

    @PreAuthorize("@ss.hasPermi('oa:book:query')")
    @GetMapping(value = "/{bookId}")
    public AjaxResult getInfo(@PathVariable("bookId") Long bookId)
    {
        return AjaxResult.success(oaBookService.selectOaBookById(bookId));
    }

    @PreAuthorize("@ss.hasPermi('oa:book:add')")
    @Log(title = "图书管理", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody OaBook oaBook)
    {
        oaBook.setCreateBy(getUsername());
        return toAjax(oaBookService.insertOaBook(oaBook));
    }

    @PreAuthorize("@ss.hasPermi('oa:book:edit')")
    @Log(title = "图书管理", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody OaBook oaBook)
    {
        oaBook.setUpdateBy(getUsername());
        return toAjax(oaBookService.updateOaBook(oaBook));
    }

    @PreAuthorize("@ss.hasPermi('oa:book:remove')")
    @Log(title = "图书管理", businessType = BusinessType.DELETE)
    @DeleteMapping("/{bookIds}")
    public AjaxResult remove(@PathVariable Long[] bookIds)
    {
        return toAjax(oaBookService.deleteOaBookByIds(bookIds));
    }
}
