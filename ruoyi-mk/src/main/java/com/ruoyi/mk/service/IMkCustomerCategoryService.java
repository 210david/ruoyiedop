package com.ruoyi.mk.service;

import java.util.List;
import com.ruoyi.mk.domain.MkCustomerCategory;

/**
 * 客户分类树 Service 接口
 *
 * @author ruoyi
 */
public interface IMkCustomerCategoryService
{
    public List<MkCustomerCategory> selectCategoryTree(MkCustomerCategory category);

    public List<MkCustomerCategory> selectCategoryList(MkCustomerCategory category);

    public MkCustomerCategory selectCategoryById(Long categoryId);

    public int insertCategory(MkCustomerCategory category);

    public int updateCategory(MkCustomerCategory category);

    public int deleteCategoryById(Long categoryId);
}
