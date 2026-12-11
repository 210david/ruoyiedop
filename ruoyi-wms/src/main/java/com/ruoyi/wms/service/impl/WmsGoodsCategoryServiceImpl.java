package com.ruoyi.wms.service.impl;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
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
        checkCategoryDeletable(categoryId);
        return categoryMapper.deleteCategoryById(categoryId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteCategoryByIds(Long[] categoryIds)
    {
        if (categoryIds == null || categoryIds.length == 0)
        {
            throw new ServiceException("请选择要删除的分类");
        }
        // 本次一起删除的集合：父子同时勾选时视为可一并删除
        Set<Long> selected = new HashSet<>();
        for (Long id : categoryIds)
        {
            selected.add(id);
        }
        // 全量分类，用于判断子节点是否在本次删除范围内
        List<WmsGoodsCategory> all = categoryMapper.selectCategoryList(new WmsGoodsCategory());
        for (Long categoryId : categoryIds)
        {
            for (WmsGoodsCategory c : all)
            {
                if (c.getParentId() != null && c.getParentId().equals(categoryId) && !selected.contains(c.getCategoryId()))
                {
                    throw new ServiceException("分类「" + getCategoryName(all, categoryId) + "」下存在未勾选的子分类，不允许删除");
                }
            }
            if (categoryMapper.countMaterialByCategory(categoryId) > 0)
            {
                throw new ServiceException("分类「" + getCategoryName(all, categoryId) + "」下存在商品物料，不允许删除；如需停用请使用停用操作");
            }
        }
        return categoryMapper.deleteCategoryByIds(categoryIds);
    }

    /** 单条删除前的引用校验 */
    private void checkCategoryDeletable(Long categoryId)
    {
        if (categoryMapper.hasChildByParentId(categoryId) > 0)
        {
            throw new ServiceException("该分类下存在子分类，不允许删除");
        }
        if (categoryMapper.countMaterialByCategory(categoryId) > 0)
        {
            throw new ServiceException("该分类下存在商品物料，不允许删除；如需停用请使用停用操作");
        }
    }

    /** 取分类名称用于错误提示 */
    private String getCategoryName(List<WmsGoodsCategory> all, Long categoryId)
    {
        for (WmsGoodsCategory c : all)
        {
            if (c.getCategoryId() != null && c.getCategoryId().equals(categoryId))
            {
                return c.getCategoryName();
            }
        }
        return String.valueOf(categoryId);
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
