package com.ruoyi.wms.mapper;

import java.util.List;
import com.ruoyi.wms.domain.WmsGoodsCategory;

/**
 * 商品分类树 Mapper
 *
 * @author ruoyi
 */
public interface WmsGoodsCategoryMapper
{
    public List<WmsGoodsCategory> selectCategoryList(WmsGoodsCategory category);

    public WmsGoodsCategory selectCategoryById(Long categoryId);

    /** 分类下是否有子节点 */
    public int hasChildByParentId(Long parentId);

    /** 分类下是否存在物料（引用保护） */
    public int countMaterialByCategory(Long categoryId);

    public int insertCategory(WmsGoodsCategory category);

    public int updateCategory(WmsGoodsCategory category);

    public int deleteCategoryById(Long categoryId);

    /** 批量删除（引用保护：有子节点或被物料引用时报错） */
    public int deleteCategoryByIds(Long[] categoryIds);
}
