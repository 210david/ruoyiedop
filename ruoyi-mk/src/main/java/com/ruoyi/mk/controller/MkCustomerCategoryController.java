package com.ruoyi.mk.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.mk.domain.MkCustomerCategory;
import com.ruoyi.mk.service.IMkCustomerCategoryService;

/**
 * 客户分类树（前台维护）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/customerCategory")
public class MkCustomerCategoryController extends BaseController
{
    @Autowired
    private IMkCustomerCategoryService categoryService;

    /** 分类树（客户管理左树、单据选择器共用） */
    @PreAuthorize("@ss.hasPermi('mk:customerCategory:list')")
    @GetMapping("/tree")
    public AjaxResult tree(MkCustomerCategory category)
    {
        return success(categoryService.selectCategoryTree(category));
    }

    @PreAuthorize("@ss.hasPermi('mk:customerCategory:list')")
    @GetMapping("/list")
    public AjaxResult list(MkCustomerCategory category)
    {
        return success(categoryService.selectCategoryList(category));
    }

    @PreAuthorize("@ss.hasPermi('mk:customerCategory:query')")
    @GetMapping("/{categoryId}")
    public AjaxResult getInfo(@PathVariable Long categoryId)
    {
        return success(categoryService.selectCategoryById(categoryId));
    }

    @PreAuthorize("@ss.hasPermi('mk:customerCategory:add')")
    @Log(title = "客户分类", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@RequestBody MkCustomerCategory category)
    {
        category.setCreateBy(getUsername());
        return toAjax(categoryService.insertCategory(category));
    }

    @PreAuthorize("@ss.hasPermi('mk:customerCategory:edit')")
    @Log(title = "客户分类", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@RequestBody MkCustomerCategory category)
    {
        category.setUpdateBy(getUsername());
        return toAjax(categoryService.updateCategory(category));
    }

    @PreAuthorize("@ss.hasPermi('mk:customerCategory:remove')")
    @Log(title = "客户分类", businessType = BusinessType.DELETE)
    @DeleteMapping("/{categoryId}")
    public AjaxResult remove(@PathVariable Long categoryId)
    {
        return toAjax(categoryService.deleteCategoryById(categoryId));
    }
}
