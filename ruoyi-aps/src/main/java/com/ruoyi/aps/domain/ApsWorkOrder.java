package com.ruoyi.aps.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 生产工单对象 aps_work_order（APS）
 *
 * APS 自有工单：计划下发生成，进度经开放接口回传累计；
 * 下发时按产品编码自动引用 pdm 生效工艺并快照版本号。
 *
 * @author ruoyi
 */
public class ApsWorkOrder extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 工单ID */
    private Long woId;

    /** 工单号（aps_wo 规则自动生成，AP 前缀与生产管控 mms 工单区分） */
    @Excel(name = "工单号")
    private String woNo;

    /** 来源计划ID（aps_plan） */
    private Long planId;

    /** 来源计划编号（冗余） */
    @Excel(name = "计划编号")
    private String planNo;

    /** 销售订单ID（冗余） */
    private Long orderId;

    /** 销售订单号（冗余） */
    @Excel(name = "订单号")
    private String orderNo;

    /** 产品ID */
    private Long productId;

    /** 产品编码 */
    @Excel(name = "产品编码")
    private String productCode;

    /** 产品名称 */
    @Excel(name = "产品名称")
    private String productName;

    /** 规格型号 */
    private String specModel;

    /** 计量单位 */
    private String unit;

    /** 工单数量 */
    @Excel(name = "工单数量")
    private BigDecimal planQty;

    /** 已完成数量（进度回传累计） */
    @Excel(name = "已完成数量")
    private BigDecimal finishQty;

    /** 不合格数量（进度回传累计） */
    private BigDecimal defectQty;

    /** 计划开始日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "计划开始日期", width = 20, dateFormat = "yyyy-MM-dd")
    private Date planStart;

    /** 计划完工日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "计划完工日期", width = 20, dateFormat = "yyyy-MM-dd")
    private Date planFinish;

    /** 实际开工时间（首次进度回传写入） */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date actualStart;

    /** 实际完工时间（完成时写入） */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date actualFinish;

    /** 优先级（字典 aps_priority） */
    @Excel(name = "优先级", dictType = "aps_priority")
    private String priority;

    /** 工艺档案ID（pdm_craft） */
    private Long craftId;

    /** 工艺编号（冗余） */
    @Excel(name = "工艺编号")
    private String craftNo;

    /** 工艺生效版本号（下发时快照） */
    private String craftVersion;

    /** 工单状态（字典 aps_wo_status） */
    @Excel(name = "工单状态", dictType = "aps_wo_status")
    private String woStatus;

    /** 下发人 */
    private String issueBy;

    /** 下发时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date issueTime;

    /** 关闭/作废原因 */
    private String closeReason;

    /** 部门ID（数据权限） */
    private Long deptId;

    /** 删除标志 */
    private String delFlag;

    /** 关闭/作废原因（瞬态入参） */
    private String reason;

    /** 同步生成的生产管控工单ID（mms_work_order.work_order_id，未同步=NULL） */
    private Long mmsWoId;

    /** 同步生成的生产管控工单号 */
    private String mmsWoNo;

    public Long getWoId() { return woId; }
    public void setWoId(Long woId) { this.woId = woId; }
    public String getWoNo() { return woNo; }
    public void setWoNo(String woNo) { this.woNo = woNo; }
    public Long getMmsWoId() { return mmsWoId; }
    public void setMmsWoId(Long mmsWoId) { this.mmsWoId = mmsWoId; }
    public String getMmsWoNo() { return mmsWoNo; }
    public void setMmsWoNo(String mmsWoNo) { this.mmsWoNo = mmsWoNo; }
    public Long getPlanId() { return planId; }
    public void setPlanId(Long planId) { this.planId = planId; }
    public String getPlanNo() { return planNo; }
    public void setPlanNo(String planNo) { this.planNo = planNo; }
    public Long getOrderId() { return orderId; }
    public void setOrderId(Long orderId) { this.orderId = orderId; }
    public String getOrderNo() { return orderNo; }
    public void setOrderNo(String orderNo) { this.orderNo = orderNo; }
    public Long getProductId() { return productId; }
    public void setProductId(Long productId) { this.productId = productId; }
    public String getProductCode() { return productCode; }
    public void setProductCode(String productCode) { this.productCode = productCode; }
    public String getProductName() { return productName; }
    public void setProductName(String productName) { this.productName = productName; }
    public String getSpecModel() { return specModel; }
    public void setSpecModel(String specModel) { this.specModel = specModel; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public BigDecimal getPlanQty() { return planQty; }
    public void setPlanQty(BigDecimal planQty) { this.planQty = planQty; }
    public BigDecimal getFinishQty() { return finishQty; }
    public void setFinishQty(BigDecimal finishQty) { this.finishQty = finishQty; }
    public BigDecimal getDefectQty() { return defectQty; }
    public void setDefectQty(BigDecimal defectQty) { this.defectQty = defectQty; }
    public Date getPlanStart() { return planStart; }
    public void setPlanStart(Date planStart) { this.planStart = planStart; }
    public Date getPlanFinish() { return planFinish; }
    public void setPlanFinish(Date planFinish) { this.planFinish = planFinish; }
    public Date getActualStart() { return actualStart; }
    public void setActualStart(Date actualStart) { this.actualStart = actualStart; }
    public Date getActualFinish() { return actualFinish; }
    public void setActualFinish(Date actualFinish) { this.actualFinish = actualFinish; }
    public String getPriority() { return priority; }
    public void setPriority(String priority) { this.priority = priority; }
    public Long getCraftId() { return craftId; }
    public void setCraftId(Long craftId) { this.craftId = craftId; }
    public String getCraftNo() { return craftNo; }
    public void setCraftNo(String craftNo) { this.craftNo = craftNo; }
    public String getCraftVersion() { return craftVersion; }
    public void setCraftVersion(String craftVersion) { this.craftVersion = craftVersion; }
    public String getWoStatus() { return woStatus; }
    public void setWoStatus(String woStatus) { this.woStatus = woStatus; }
    public String getIssueBy() { return issueBy; }
    public void setIssueBy(String issueBy) { this.issueBy = issueBy; }
    public Date getIssueTime() { return issueTime; }
    public void setIssueTime(Date issueTime) { this.issueTime = issueTime; }
    public String getCloseReason() { return closeReason; }
    public void setCloseReason(String closeReason) { this.closeReason = closeReason; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public String getReason() { return reason; }
    public void setReason(String reason) { this.reason = reason; }
}
