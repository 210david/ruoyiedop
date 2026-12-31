package com.ruoyi.pdm.domain;

import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 工艺加工参数明细对象 pdm_craft_param
 *
 * 结构化工艺参数：按工序维护字段级参数（温度/时间/转速/配比等），非仅附件。
 *
 * @author ruoyi
 */
public class PdmCraftParam extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 参数ID */
    private Long paramId;

    /** 工艺档案ID */
    private Long craftId;

    /** 工序名称（如清洗/切分/烘干/萃取/包装） */
    private String processName;

    /** 参数名称（如温度/时间/转速/配比） */
    private String paramKey;

    /** 参数值（如 65/30min/120r） */
    private String paramValue;

    /** 参数单位（℃/min/rpm 等） */
    private String unit;

    /** 允差范围（如 ±2） */
    private String tolerance;

    /** 排序号 */
    private Integer orderNum;

    public Long getParamId() { return paramId; }
    public void setParamId(Long paramId) { this.paramId = paramId; }
    public Long getCraftId() { return craftId; }
    public void setCraftId(Long craftId) { this.craftId = craftId; }
    public String getProcessName() { return processName; }
    public void setProcessName(String processName) { this.processName = processName; }
    public String getParamKey() { return paramKey; }
    public void setParamKey(String paramKey) { this.paramKey = paramKey; }
    public String getParamValue() { return paramValue; }
    public void setParamValue(String paramValue) { this.paramValue = paramValue; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public String getTolerance() { return tolerance; }
    public void setTolerance(String tolerance) { this.tolerance = tolerance; }
    public Integer getOrderNum() { return orderNum; }
    public void setOrderNum(Integer orderNum) { this.orderNum = orderNum; }
}
