package com.ruoyi.wms.mapper;

import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.wms.domain.WmsMaterial;

/**
 * 物料管理Mapper接口
 *
 * @author ruoyi
 */
public interface WmsMaterialMapper
{
    public WmsMaterial selectMaterialByCode(String materialCode);

    public List<WmsMaterial> selectMaterialList(WmsMaterial material);

    public WmsMaterial selectMaterialById(Long materialId);

    public int insertMaterial(WmsMaterial material);

    public int updateMaterial(WmsMaterial material);

    /** 统计未被删除的商品数量（批量设置分类前校验ID有效性） */
    public int countMaterialByIds(@Param("ids") Long[] ids);

    /** 仅更新商品所属分类（商品管理页分类维护专用，其他字段不可改） */
    public int updateMaterialCategory(@Param("ids") Long[] ids,
            @Param("goodsCategoryId") Long goodsCategoryId,
            @Param("updateBy") String updateBy);

    public int deleteMaterialByIds(Long[] materialIds);

}
