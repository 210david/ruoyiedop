package com.ruoyi.aps.mapper;

import java.util.List;
import com.ruoyi.aps.domain.ApsWoMaterial;

/**
 * APS工单物料需求 Mapper 接口
 *
 * @author ruoyi
 */
public interface ApsWoMaterialMapper
{
    /** 查询物料需求列表 */
    public List<ApsWoMaterial> selectMaterialList(ApsWoMaterial material);

    /** 查询物料需求 */
    public ApsWoMaterial selectMaterialById(Long materialReqId);

    /** 新增物料需求 */
    public int insertMaterial(ApsWoMaterial material);

    /** 修改物料需求（领料回写/状态） */
    public int updateMaterial(ApsWoMaterial material);

    /** 删除物料需求（软删除） */
    public int deleteMaterialByIds(Long[] materialReqIds);

    /** 删除工单的物料需求（软删除，下发重算用） */
    public int deleteMaterialByWoId(Long woId);
}
