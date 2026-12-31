package com.ruoyi.aps.service;

import java.util.List;
import com.ruoyi.aps.domain.ApsWoMaterial;

/**
 * APS工单物料需求 Service 接口
 *
 * @author ruoyi
 */
public interface IApsWoMaterialService
{
    public List<ApsWoMaterial> selectMaterialList(ApsWoMaterial material);

    public ApsWoMaterial selectMaterialById(Long materialReqId);

    /** 新增（手工补充） */
    public int insertMaterial(ApsWoMaterial material);

    /** 修改 */
    public int updateMaterial(ApsWoMaterial material);

    public int deleteMaterialByIds(Long[] materialReqIds);

    /**
     * 工单下发时按工单自动展开物料需求：
     * 以工单产品为需求主体（单耗1），后续可按 BOM 展开扩展；
     * 生成后向仓储角色推送领料待办。
     */
    public void generateMaterialForWo(com.ruoyi.aps.domain.ApsWorkOrder wo, String operator);

    /**
     * 仓储领料回写：累计已领数量并刷新状态（待领料/部分领料/已领齐）；
     * 需求数量无法满足时置缺口预警并生成采购线索待办。
     */
    public int issueMaterial(Long materialReqId, java.math.BigDecimal issueQty, String operator);
}
