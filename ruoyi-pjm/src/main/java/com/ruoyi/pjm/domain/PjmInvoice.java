package com.ruoyi.pjm.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 项目开票记录 pjm_invoice
 */
public class PjmInvoice extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long invoiceId;

    /** 开票单号 */
    @Excel(name = "开票单号", width = 20)
    private String invoiceNo;
    private Long projectId;

    /** 关联回款ID（弱关联，可空） */
    private Long paymentId;

    /** 发票类型（字典 pjm_invoice_type） */
    @Excel(name = "发票类型", dictType = "pjm_invoice_type")
    private String invoiceType;

    /** 发票状态（字典 pjm_invoice_status: 0待开票 1已开票 2已作废） */
    @Excel(name = "发票状态", dictType = "pjm_invoice_status")
    private String invoiceStatus;

    @Excel(name = "开票金额")
    private BigDecimal invoiceAmount;

    /** 税率(%) */
    @Excel(name = "税率(%)")
    private BigDecimal taxRate;

    @Excel(name = "税额")
    private BigDecimal taxAmount;

    /** 发票抬头 */
    @Excel(name = "发票抬头", width = 30)
    private String invoiceTitle;

    /** 纳税人识别号 */
    @Excel(name = "纳税人识别号", width = 24)
    private String taxNo;

    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "开票日期", width = 14, dateFormat = "yyyy-MM-dd")
    private Date invoiceDate;

    /** 发票附件（多个url逗号分隔，必须上传） */
    private String invoiceAttachment;

    private String delFlag;

    /** 关联查询字段 */
    @Excel(name = "项目名称", width = 30)
    private String projectName;
    @Excel(name = "项目编号", width = 20)
    private String projectNo;
    private String paymentNo;

    public Long getInvoiceId() { return invoiceId; }
    public void setInvoiceId(Long invoiceId) { this.invoiceId = invoiceId; }
    public String getInvoiceNo() { return invoiceNo; }
    public void setInvoiceNo(String invoiceNo) { this.invoiceNo = invoiceNo; }
    public Long getProjectId() { return projectId; }
    public void setProjectId(Long projectId) { this.projectId = projectId; }
    public Long getPaymentId() { return paymentId; }
    public void setPaymentId(Long paymentId) { this.paymentId = paymentId; }
    public String getInvoiceType() { return invoiceType; }
    public void setInvoiceType(String invoiceType) { this.invoiceType = invoiceType; }
    public String getInvoiceStatus() { return invoiceStatus; }
    public void setInvoiceStatus(String invoiceStatus) { this.invoiceStatus = invoiceStatus; }
    public BigDecimal getInvoiceAmount() { return invoiceAmount; }
    public void setInvoiceAmount(BigDecimal invoiceAmount) { this.invoiceAmount = invoiceAmount; }
    public BigDecimal getTaxRate() { return taxRate; }
    public void setTaxRate(BigDecimal taxRate) { this.taxRate = taxRate; }
    public BigDecimal getTaxAmount() { return taxAmount; }
    public void setTaxAmount(BigDecimal taxAmount) { this.taxAmount = taxAmount; }
    public String getInvoiceTitle() { return invoiceTitle; }
    public void setInvoiceTitle(String invoiceTitle) { this.invoiceTitle = invoiceTitle; }
    public String getTaxNo() { return taxNo; }
    public void setTaxNo(String taxNo) { this.taxNo = taxNo; }
    public Date getInvoiceDate() { return invoiceDate; }
    public void setInvoiceDate(Date invoiceDate) { this.invoiceDate = invoiceDate; }
    public String getInvoiceAttachment() { return invoiceAttachment; }
    public void setInvoiceAttachment(String invoiceAttachment) { this.invoiceAttachment = invoiceAttachment; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public String getProjectName() { return projectName; }
    public void setProjectName(String projectName) { this.projectName = projectName; }
    public String getProjectNo() { return projectNo; }
    public void setProjectNo(String projectNo) { this.projectNo = projectNo; }
    public String getPaymentNo() { return paymentNo; }
    public void setPaymentNo(String paymentNo) { this.paymentNo = paymentNo; }
}
