package com.ruoyi.wms.domain.vo;

import java.util.List;

/**
 * 商品分类批量设置入参。
 * 商品管理页只允许修改「商品所属分类」，因此该对象仅承载商品ID与分类ID，
 * 不暴露物料编码、名称、价格等其他可写字段。
 *
 * @author ruoyi
 */
public class WmsMaterialCategoryBatchVO
{
    /** 待设置分类的商品ID集合 */
    private List<Long> materialIds;

    /** 目标商品分类ID（为空表示清空分类） */
    private Long goodsCategoryId;

    public List<Long> getMaterialIds()
    {
        return materialIds;
    }

    public void setMaterialIds(List<Long> materialIds)
    {
        this.materialIds = materialIds;
    }

    public Long getGoodsCategoryId()
    {
        return goodsCategoryId;
    }

    public void setGoodsCategoryId(Long goodsCategoryId)
    {
        this.goodsCategoryId = goodsCategoryId;
    }
}
