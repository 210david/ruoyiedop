package com.ruoyi.mk.mapper;

import java.util.List;
import com.ruoyi.mk.domain.MkCustomerCategory;

/**
 * 客户分类树 Mapper
 *
 * @author ruoyi
 */
public interface MkCustomerCategoryMapper
{
    public List<MkCustomerCategory> selectCategoryList(MkCustomerCategory category);

    public MkCustomerCategory selectCategoryById(Long categoryId);

    public int hasChildByParentId(Long parentId);

    /** 分类下是否存在客户（引用保护） */
    public int countCustomerByCategory(Long categoryId);

    public int insertCategory(MkCustomerCategory category);

    public int updateCategory(MkCustomerCategory category);

    public int deleteCategoryById(Long categoryId);
}
