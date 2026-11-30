package com.ruoyi.wms.service.impl;

import java.util.ArrayList;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.wms.domain.WmsGoodsCategory;
import com.ruoyi.wms.mapper.WmsGoodsCategoryMapper;
import com.ruoyi.wms.service.IWmsGoodsCategoryService;

/**
 * 商品分类树 Service 实现
 *
 * @author ruoyi
 */
@Service
public class WmsGoodsCategoryServiceImpl implements IWmsGoodsCategoryService
{
    @Autowired
    private WmsGoodsCategoryMapper categoryMapper;

    @Override
    public List<WmsGoodsCategory> selectCategoryTree(WmsGoodsCategory category)
    {
        List<WmsGoodsCategory> list = categoryMapper.selectCategoryList(category);
        return buildTree(list);
    }

    @Override
    public List<WmsGoodsCategory> selectCategoryList(WmsGoodsCategory category)
    {
        return categoryMapper.selectCategoryList(category);
    }

    @Override
    public WmsGoodsCategory selectCategoryById(Long categoryId)
    {
        return categoryMapper.selectCategoryById(categoryId);
    }

    @Override
    public int insertCategory(WmsGoodsCategory category)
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
    public int updateCategory(WmsGoodsCategory category)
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
        if (categoryMapper.countMaterialByCategory(categoryId) > 0)
        {
            throw new ServiceException("该分类下存在商品物料，不允许删除；如需停用请使用停用操作");
        }
        return categoryMapper.deleteCategoryById(categoryId);
    }

    /** 组装树结构 */
    private List<WmsGoodsCategory> buildTree(List<WmsGoodsCategory> list)
    {
        List<WmsGoodsCategory> trees = new ArrayList<>();
        for (WmsGoodsCategory node : list)
        {
            if (node.getParentId() == null || node.getParentId() == 0L)
            {
                trees.add(buildChildren(node, list));
            }
        }
        return trees;
    }

    private WmsGoodsCategory buildChildren(WmsGoodsCategory node, List<WmsGoodsCategory> list)
    {
        List<WmsGoodsCategory> children = new ArrayList<>();
        for (WmsGoodsCategory item : list)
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
