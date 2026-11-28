package com.ruoyi.mk.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;
import java.util.List;

/**
 * 报价单 mk_quotation
 *
 * 状态流转说明：
 * 0=草稿 → 提交 → 1=待审核
 * 1=待审核 → 审核通过 → 2=已审核 / 审核驳回 → 5=已驳回
 * 5=已驳回 → 修改 → 1=待审核
 * 2=已审核 → 转订单 → 3=已转订单
 * 0/1/2 → 作废 → 6=已作废
 *
 * @author ruoyi
 */
public class MkQuotation extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 报价单ID */
    private Long quotationId;

    /** 报价单编号 */
    @Excel(name = "报价单编号")
    private String quotationNo;

    /** 关联商机ID */
    private Long opportunityId;

    /** 商机名称 */
    private String opportunityName;

    /** 客户ID */
    private Long customerId;

    /** 客户名称 */
    @Excel(name = "客户名称")
    private String customerName;

    /** 报价总金额 */
    @Excel(name = "报价总金额")
    private BigDecimal quotationAmount;

    /** 报价状态（0草稿 1待审核 2已审核 3已转订单 5已驳回 6已作废） */
    @Excel(name = "报价状态", dictType = "marketing_quotation_status")
    private String quotationStatus;

    /** 报价有效期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "报价有效期", dateFormat = "yyyy-MM-dd")
    private Date validDate;

    /** 审核人 */
    private String auditBy;

    /** 审核时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date auditTime;

    /** 审核意见 */
    private String auditOpinion;

    /** 作废原因 */
    private String cancelReason;

    /** 负责人ID */
    private Long userId;

    /** 负责人名称 */
    @Excel(name = "负责人")
    private String userName;

    /** 部门ID */
    private Long deptId;

    /** 部门名称 */
    @Excel(name = "部门")
    private String deptName;

    /** 删除标志 */
    private String delFlag;

    /** 报价明细列表 */
    private List<MkQuotationDetail> itemList;

    public Long getQuotationId() { return quotationId; }
    public void setQuotationId(Long quotationId) { this.quotationId = quotationId; }
    public String getQuotationNo() { return quotationNo; }
    public void setQuotationNo(String quotationNo) { this.quotationNo = quotationNo; }
    public Long getOpportunityId() { return opportunityId; }
    public void setOpportunityId(Long opportunityId) { this.opportunityId = opportunityId; }
    public String getOpportunityName() { return opportunityName; }
    public void setOpportunityName(String opportunityName) { this.opportunityName = opportunityName; }
    public Long getCustomerId() { return customerId; }
    public void setCustomerId(Long customerId) { this.customerId = customerId; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public BigDecimal getQuotationAmount() { return quotationAmount; }
    public void setQuotationAmount(BigDecimal quotationAmount) { this.quotationAmount = quotationAmount; }
    public String getQuotationStatus() { return quotationStatus; }
    public void setQuotationStatus(String quotationStatus) { this.quotationStatus = quotationStatus; }
    public Date getValidDate() { return validDate; }
    public void setValidDate(Date validDate) { this.validDate = validDate; }
    public String getAuditBy() { return auditBy; }
    public void setAuditBy(String auditBy) { this.auditBy = auditBy; }
    public Date getAuditTime() { return auditTime; }
    public void setAuditTime(Date auditTime) { this.auditTime = auditTime; }
    public String getAuditOpinion() { return auditOpinion; }
    public void setAuditOpinion(String auditOpinion) { this.auditOpinion = auditOpinion; }
    public String getCancelReason() { return cancelReason; }
    public void setCancelReason(String cancelReason) { this.cancelReason = cancelReason; }
    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }
    public String getUserName() { return userName; }
    public void setUserName(String userName) { this.userName = userName; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public String getDeptName() { return deptName; }
    public void setDeptName(String deptName) { this.deptName = deptName; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public List<MkQuotationDetail> getItemList() { return itemList; }
    public void setItemList(List<MkQuotationDetail> itemList) { this.itemList = itemList; }
}
