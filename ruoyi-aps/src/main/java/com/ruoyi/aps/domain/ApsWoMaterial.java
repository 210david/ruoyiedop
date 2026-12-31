package com.ruoyi.aps.domain;

import java.math.BigDecimal;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * APS工单物料需求对象 aps_wo_material
 *
 * 排程下发工单时按工单自动展开物料需求，仓储领料回写、缺口预警生成采购线索。
 * 方案依据：《计划排程模块差距分析与改造建议》第6条 物料需求联动。
 *
 * @author ruoyi
 */
public class ApsWoMaterial extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 需求ID */
    private Long materialReqId;

    /** 工单ID */
    private Long woId;

    /** 工单号 */
    @Excel(name = "工单号")
    private String woNo;

    /** 物料/产品档案ID */
    private Long materialId;

    /** 物料编码 */
    @Excel(name = "物料编码")
    private String materialCode;

    /** 物料名称 */
    @Excel(name = "物料名称")
    private String materialName;

    /** 规格型号 */
    @Excel(name = "规格型号")
    private String specModel;

    /** 单位 */
    @Excel(name = "单位")
    private String unit;

    /** 需求数量 */
    @Excel(name = "需求数量")
    private BigDecimal requireQty;

    /** 已领数量 */
    @Excel(name = "已领数量")
    private BigDecimal issuedQty;

    /** 状态（字典 aps_material_status） */
    @Excel(name = "状态", dictType = "aps_material_status")
    private String requireStatus;

    /** 来源（字典 aps_material_source：1=工单自动展开,2=手工补充） */
    @Excel(name = "来源", dictType = "aps_material_source")
    private String sourceType;

    /** 删除标志（0存在 2删除） */
    private String delFlag;

    public Long getMaterialReqId() { return materialReqId; }
    public void setMaterialReqId(Long materialReqId) { this.materialReqId = materialReqId; }
    public Long getWoId() { return woId; }
    public void setWoId(Long woId) { this.woId = woId; }
    public String getWoNo() { return woNo; }
    public void setWoNo(String woNo) { this.woNo = woNo; }
    public Long getMaterialId() { return materialId; }
    public void setMaterialId(Long materialId) { this.materialId = materialId; }
    public String getMaterialCode() { return materialCode; }
    public void setMaterialCode(String materialCode) { this.materialCode = materialCode; }
    public String getMaterialName() { return materialName; }
    public void setMaterialName(String materialName) { this.materialName = materialName; }
    public String getSpecModel() { return specModel; }
    public void setSpecModel(String specModel) { this.specModel = specModel; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public BigDecimal getRequireQty() { return requireQty; }
    public void setRequireQty(BigDecimal requireQty) { this.requireQty = requireQty; }
    public BigDecimal getIssuedQty() { return issuedQty; }
    public void setIssuedQty(BigDecimal issuedQty) { this.issuedQty = issuedQty; }
    public String getRequireStatus() { return requireStatus; }
    public void setRequireStatus(String requireStatus) { this.requireStatus = requireStatus; }
    public String getSourceType() { return sourceType; }
    public void setSourceType(String sourceType) { this.sourceType = sourceType; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
