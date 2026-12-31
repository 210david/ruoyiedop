package com.ruoyi.pdm.mapper;

import java.util.List;
import com.ruoyi.pdm.domain.PdmCraft;
import com.ruoyi.pdm.domain.PdmCraftParam;
import com.ruoyi.pdm.domain.PdmCraftSpec;

/**
 * 工艺档案 Mapper 接口
 *
 * @author ruoyi
 */
public interface PdmCraftMapper
{
    public List<PdmCraft> selectCraftList(PdmCraft craft);

    public PdmCraft selectCraftById(Long craftId);

    /** 按产品编码查询生效工艺（工单引用入口：仅“已发布”且含生效版本） */
    public PdmCraft selectEffectiveCraftByProductCode(String productCode);

    public int insertCraft(PdmCraft craft);

    public int updateCraft(PdmCraft craft);

    public int deleteCraftByIds(Long[] craftIds);

    public List<PdmCraftParam> selectParamByCraftId(Long craftId);

    public int batchInsertParam(List<PdmCraftParam> list);

    public int deleteParamByCraftId(Long craftId);

    public List<PdmCraftSpec> selectSpecByCraftId(Long craftId);

    public int batchInsertSpec(List<PdmCraftSpec> list);

    public int deleteSpecByCraftId(Long craftId);
}
