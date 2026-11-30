package com.ruoyi.mk.service.impl;

import java.util.ArrayList;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.MkCustomerCategory;
import com.ruoyi.mk.mapper.MkCustomerCategoryMapper;
import com.ruoyi.mk.service.IMkCustomerCategoryService;

/**
 * 客户分类树 Service 实现
 *
 * @author ruoyi
 */
@Service
public class MkCustomerCategoryServiceImpl implements IMkCustomerCategoryService
{
    @Autowired
    private MkCustomerCategoryMapper categoryMapper;

    @Override
    public List<MkCustomerCategory> selectCategoryTree(MkCustomerCategory category)
    {
        return buildTree(categoryMapper.selectCategoryList(category));
    }

    @Override
    public List<MkCustomerCategory> selectCategoryList(MkCustomerCategory category)
    {
        return categoryMapper.selectCategoryList(category);
    }

    @Override
    public MkCustomerCategory selectCategoryById(Long categoryId)
    {
        return categoryMapper.selectCategoryById(categoryId);
    }

    @Override
    public int insertCategory(MkCustomerCategory category)
    {
        if (category.getParentId() == null)
        {
            category.setParentId(0L);
        }
        if (StringUtils.isEmpty(category.getStatus()))
        {
            category.setStatus("0");
        }
        return categoryMapper.insertCategory(category);
    }

    @Override
    public int updateCategory(MkCustomerCategory category)
    {
        if (category.getCategoryId() != null && category.getCategoryId().equals(category.getParentId()))
        {
            throw new ServiceException("父分类不能选择自身");
        }
        return categoryMapper.updateCategory(category);
    }

    @Override
    public int deleteCategoryById(Long categoryId)
    {
        if (categoryMapper.hasChildByParentId(categoryId) > 0)
        {
            throw new ServiceException("该分类下存在子分类，不允许删除");
        }
        if (categoryMapper.countCustomerByCategory(categoryId) > 0)
        {
            throw new ServiceException("该分类下存在客户，不允许删除；如需停用请使用停用操作");
        }
        return categoryMapper.deleteCategoryById(categoryId);
    }

    private List<MkCustomerCategory> buildTree(List<MkCustomerCategory> list)
    {
        List<MkCustomerCategory> trees = new ArrayList<>();
        for (MkCustomerCategory node : list)
        {
            if (node.getParentId() == null || node.getParentId() == 0L)
            {
                trees.add(buildChildren(node, list));
            }
        }
        return trees;
    }

    private MkCustomerCategory buildChildren(MkCustomerCategory node, List<MkCustomerCategory> list)
    {
        List<MkCustomerCategory> children = new ArrayList<>();
        for (MkCustomerCategory item : list)
        {
            if (node.getCategoryId() != null && node.getCategoryId().equals(item.getParentId()))
            {
                children.add(buildChildren(item, list));
            }
        }
        node.setChildren(children);
        return node;
    }
}
