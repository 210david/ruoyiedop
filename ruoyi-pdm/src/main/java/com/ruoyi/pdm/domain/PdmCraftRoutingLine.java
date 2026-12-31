package com.ruoyi.pdm.domain;

import java.math.BigDecimal;
import java.io.Serializable;

/**
 * 工艺路线明细对象 pdm_craft_routing_line（每行一道工序）
 *
 * @author ruoyi
 */
public class PdmCraftRoutingLine implements Serializable
{
    private static final long serialVersionUID = 1L;

    /** 明细ID */
    private Long lineId;

    /** 工艺路线ID */
    private Long routingId;

    /** 工序顺序（10,20,30…） */
    private Integer opSeq;

    /** 工序名称 */
    private String processName;

    /** 标准工时（小时/单件） */
    private BigDecimal standardHours;

    /** 准备工时（小时） */
    private BigDecimal prepareHours;

    /** 良率% */
    private BigDecimal yieldRate;

    /** 工序说明 */
    private String operationDesc;

    /** 备注 */
    private String remark;

    public Long getLineId() { return lineId; }
    public void setLineId(Long lineId) { this.lineId = lineId; }
    public Long getRoutingId() { return routingId; }
    public void setRoutingId(Long routingId) { this.routingId = routingId; }
    public Integer getOpSeq() { return opSeq; }
    public void setOpSeq(Integer opSeq) { this.opSeq = opSeq; }
    public String getProcessName() { return processName; }
    public void setProcessName(String processName) { this.processName = processName; }
    public BigDecimal getStandardHours() { return standardHours; }
    public void setStandardHours(BigDecimal standardHours) { this.standardHours = standardHours; }
    public BigDecimal getPrepareHours() { return prepareHours; }
    public void setPrepareHours(BigDecimal prepareHours) { this.prepareHours = prepareHours; }
    public BigDecimal getYieldRate() { return yieldRate; }
    public void setYieldRate(BigDecimal yieldRate) { this.yieldRate = yieldRate; }
    public String getOperationDesc() { return operationDesc; }
    public void setOperationDesc(String operationDesc) { this.operationDesc = operationDesc; }
    public String getRemark() { return remark; }
    public void setRemark(String remark) { this.remark = remark; }
}
