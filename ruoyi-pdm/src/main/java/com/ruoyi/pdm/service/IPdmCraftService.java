package com.ruoyi.pdm.service;

import java.util.List;
import com.ruoyi.pdm.domain.PdmCraft;

/**
 * 工艺档案 Service 接口
 *
 * @author ruoyi
 */
public interface IPdmCraftService
{
    public List<PdmCraft> selectCraftList(PdmCraft craft);

    public PdmCraft selectCraftById(Long craftId);

    /** 按产品编码查询生效工艺（供工单/生产模块引用） */
    public PdmCraft selectEffectiveCraftByProductCode(String productCode);

    public int insertCraft(PdmCraft craft);

    public int updateCraft(PdmCraft craft);

    /** 工艺发布（生成生效版本，旧版本自动转历史；已发布工艺修订自动升版回编制中） */
    public int publishCraft(Long craftId, String remark);

    public int deleteCraftByIds(Long[] craftIds);

    public int disableCraft(Long craftId, String remark);

    public int enableCraft(Long craftId);
}
