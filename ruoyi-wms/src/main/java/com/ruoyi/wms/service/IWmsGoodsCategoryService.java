package com.ruoyi.wms.service;

import java.util.List;
import com.ruoyi.wms.domain.WmsGoodsCategory;

/**
 * 商品分类树 Service 接口
 *
 * @author ruoyi
 */
public interface IWmsGoodsCategoryService
{
    /** 获取分类树（含停用节点用于维护；前台选择传 status='0'） */
    public List<WmsGoodsCategory> selectCategoryTree(WmsGoodsCategory category);

    public List<WmsGoodsCategory> selectCategoryList(WmsGoodsCategory category);

    public WmsGoodsCategory selectCategoryById(Long categoryId);

    public int insertCategory(WmsGoodsCategory category);

    public int updateCategory(WmsGoodsCategory category);

    /** 删除（引用保护：有子节点或被物料引用时报错） */
    public int deleteCategoryById(Long categoryId);

    /** 批量删除（引用保护：有子节点或被物料引用时报错） */
    public int deleteCategoryByIds(Long[] categoryIds);
}
