package com.ruoyi.aps.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 生产计划对象 aps_plan
 *
 * 计划编制/调整/下发主表；下发时一键生成 APS 生产工单。
 *
 * @author ruoyi
 */
public class ApsPlan extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 计划ID */
    private Long planId;

    /** 计划编号（aps_plan 规则自动生成） */
    @Excel(name = "计划编号")
    private String planNo;

    /** 计划名称 */
    @Excel(name = "计划名称")
    private String planName;

    /** 来源需求ID（aps_demand，手工计划为空） */
    private Long demandId;

    /** 销售订单ID（冗余） */
    private Long orderId;

    /** 销售订单号（冗余） */
    @Excel(name = "订单号")
    private String orderNo;

    /** 客户名称（冗余） */
    @Excel(name = "客户名称")
    private String customerName;

    /** 是否出口订单（0=否,1=是） */
    @Excel(name = "出口订单", readConverterExp = "0=否,1=是")
    private String isExport;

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

    /** 计划数量 */
    @Excel(name = "计划数量")
    private BigDecimal planQty;

    /** 计划开始日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "计划开始日期", width = 20, dateFormat = "yyyy-MM-dd")
    private Date planStart;

    /** 计划完工日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "计划完工日期", width = 20, dateFormat = "yyyy-MM-dd")
    private Date planFinish;

    /** 优先级（字典 aps_priority） */
    @Excel(name = "优先级", dictType = "aps_priority")
    private String priority;

    /** 计划状态（字典 aps_plan_status） */
    @Excel(name = "计划状态", dictType = "aps_plan_status")
    private String planStatus;

    /** 下发人 */
    private String issueBy;

    /** 下发时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date issueTime;

    /** 部门ID（数据权限） */
    private Long deptId;

    /** 删除标志 */
    private String delFlag;

    /** 取消原因（瞬态入参） */
    private String cancelReason;

    public Long getPlanId() { return planId; }
    public void setPlanId(Long planId) { this.planId = planId; }
    public String getPlanNo() { return planNo; }
    public void setPlanNo(String planNo) { this.planNo = planNo; }
    public String getPlanName() { return planName; }
    public void setPlanName(String planName) { this.planName = planName; }
    public Long getDemandId() { return demandId; }
    public void setDemandId(Long demandId) { this.demandId = demandId; }
    public Long getOrderId() { return orderId; }
    public void setOrderId(Long orderId) { this.orderId = orderId; }
    public String getOrderNo() { return orderNo; }
    public void setOrderNo(String orderNo) { this.orderNo = orderNo; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public String getIsExport() { return isExport; }
    public void setIsExport(String isExport) { this.isExport = isExport; }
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
    public Date getPlanStart() { return planStart; }
    public void setPlanStart(Date planStart) { this.planStart = planStart; }
    public Date getPlanFinish() { return planFinish; }
    public void setPlanFinish(Date planFinish) { this.planFinish = planFinish; }
    public String getPriority() { return priority; }
    public void setPriority(String priority) { this.priority = priority; }
    public String getPlanStatus() { return planStatus; }
    public void setPlanStatus(String planStatus) { this.planStatus = planStatus; }
    public String getIssueBy() { return issueBy; }
    public void setIssueBy(String issueBy) { this.issueBy = issueBy; }
    public Date getIssueTime() { return issueTime; }
    public void setIssueTime(Date issueTime) { this.issueTime = issueTime; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public String getCancelReason() { return cancelReason; }
    public void setCancelReason(String cancelReason) { this.cancelReason = cancelReason; }
}
