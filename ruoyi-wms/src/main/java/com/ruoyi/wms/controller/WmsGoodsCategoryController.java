package com.ruoyi.wms.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.wms.domain.WmsGoodsCategory;
import com.ruoyi.wms.service.IWmsGoodsCategoryService;

/**
 * 商品分类树（前台维护）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/wms/goodsCategory")
public class WmsGoodsCategoryController extends BaseController
{
    @Autowired
    private IWmsGoodsCategoryService categoryService;

    /** 分类树（商品管理左树、单据选择器共用） */
    @PreAuthorize("@ss.hasPermi('wms:goodsCategory:list')")
    @GetMapping("/tree")
    public AjaxResult tree(WmsGoodsCategory category)
    {
        return success(categoryService.selectCategoryTree(category));
    }

    @PreAuthorize("@ss.hasPermi('wms:goodsCategory:list')")
    @GetMapping("/list")
    public AjaxResult list(WmsGoodsCategory category)
    {
        return success(categoryService.selectCategoryList(category));
    }

    @PreAuthorize("@ss.hasPermi('wms:goodsCategory:query')")
    @GetMapping("/{categoryId}")
    public AjaxResult getInfo(@PathVariable Long categoryId)
    {
        return success(categoryService.selectCategoryById(categoryId));
    }

    @PreAuthorize("@ss.hasPermi('wms:goodsCategory:add')")
    @Log(title = "商品分类", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@RequestBody WmsGoodsCategory category)
    {
        category.setCreateBy(getUsername());
        return toAjax(categoryService.insertCategory(category));
    }

    @PreAuthorize("@ss.hasPermi('wms:goodsCategory:edit')")
    @Log(title = "商品分类", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@RequestBody WmsGoodsCategory category)
    {
        category.setUpdateBy(getUsername());
        return toAjax(categoryService.updateCategory(category));
    }

    @PreAuthorize("@ss.hasPermi('wms:goodsCategory:remove')")
    @Log(title = "商品分类", businessType = BusinessType.DELETE)
    @DeleteMapping("/{categoryId}")
    public AjaxResult remove(@PathVariable Long categoryId)
    {
        return toAjax(categoryService.deleteCategoryById(categoryId));
    }

    /** 批量删除：父子同时勾选可一并删除，被物料引用的分类仍拦截 */
    @PreAuthorize("@ss.hasPermi('wms:goodsCategory:remove')")
    @Log(title = "商品分类", businessType = BusinessType.DELETE)
    @DeleteMapping("/batch/{categoryIds}")
    public AjaxResult batchRemove(@PathVariable Long[] categoryIds)
    {
        return toAjax(categoryService.deleteCategoryByIds(categoryIds));
    }
}
