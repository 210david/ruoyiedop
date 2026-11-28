package com.ruoyi.fin.domain;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

import java.math.BigDecimal;
import java.util.Date;

/**
 * 费用管理对象 fin_expense
 *
 * <p>【合同51：费用管理】费用单录入（差旅/办公/招待等）、审核、导出。
 * 会计期间按费用日期自动归集（YYYYMM），用于与预算管理对账。</p>
 *
 * @author ruoyi
 */
public class FinExpense extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 费用单ID */
    private Long expenseId;

    /** 单据编号 */
    @Excel(name = "单据编号")
    private String expenseNo;

    /** 费用类型 */
    @Excel(name = "费用类型")
    private String expenseType;

    /** 费用摘要 */
    @Excel(name = "费用摘要")
    private String title;

    /** 费用金额 */
    @Excel(name = "费用金额")
    private BigDecimal amount;

    /** 费用日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "费用日期", width = 30, dateFormat = "yyyy-MM-dd")
    private Date expenseDate;

    /** 会计期间 YYYYMM（按费用日期归集，非录入字段） */
    private String period;

    /** 状态（0草稿 1已审核 2已作废） */
    @Excel(name = "状态", readConverterExp = "0=草稿,1=已审核,2=已作废")
    private String status;

    /** 审核人 */
    private String auditBy;

    /** 审核时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date auditTime;

    /** 审核意见 */
    @Excel(name = "审核意见")
    private String auditRemark;

    /** 删除标志（0存在 2删除） */
    private String delFlag;

    public Long getExpenseId() { return expenseId; }
    public void setExpenseId(Long expenseId) { this.expenseId = expenseId; }

    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }

    public String getExpenseNo() { return expenseNo; }
    public void setExpenseNo(String expenseNo) { this.expenseNo = expenseNo; }

    public String getExpenseType() { return expenseType; }
    public void setExpenseType(String expenseType) { this.expenseType = expenseType; }

    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }

    public BigDecimal getAmount() { return amount; }
    public void setAmount(BigDecimal amount) { this.amount = amount; }

    public Date getExpenseDate() { return expenseDate; }
    public void setExpenseDate(Date expenseDate) { this.expenseDate = expenseDate; }

    public String getPeriod() { return period; }
    public void setPeriod(String period) { this.period = period; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getAuditBy() { return auditBy; }
    public void setAuditBy(String auditBy) { this.auditBy = auditBy; }

    public Date getAuditTime() { return auditTime; }
    public void setAuditTime(Date auditTime) { this.auditTime = auditTime; }

    public String getAuditRemark() { return auditRemark; }
    public void setAuditRemark(String auditRemark) { this.auditRemark = auditRemark; }
}
