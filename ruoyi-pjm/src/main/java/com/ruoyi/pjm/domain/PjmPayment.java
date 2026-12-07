package com.ruoyi.pjm.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 项目收款记录 pjm_payment
 */
public class PjmPayment extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long paymentId;
    private String paymentNo;
    private Long projectId;
    private Integer periodNo;
    private BigDecimal amount;

    /** 款项类型：1工程进度款 2质保金收回 3其他 */
    private String receiptType;

    @JsonFormat(pattern = "yyyy-MM-dd")
    private Date paymentDate;

    private String payer;
    private String delFlag;

    /** 回款凭证（多个url逗号分隔） */
    private String voucherUrls;

    /** 关联查询字段 */
    private String projectName;
    private String projectNo;

    /** 汇总字段 */
    private BigDecimal contractAmount;
    private BigDecimal receivedAmount;

    /** 汇总字段：实际结算金额（来自 pjm_project） */
    private BigDecimal settlementAmount;

    /** 汇总字段：合同质保金额（来自 pjm_project） */
    private BigDecimal warrantyAmount;

    /** 汇总字段：质保金百分比（来自 pjm_project） */
    private BigDecimal warrantyPercent;

    /** 汇总字段：质保到期日（来自 pjm_project） */
    @JsonFormat(pattern = "yyyy-MM-dd")
    private Date warrantyEndDate;

    /** 汇总字段：已收工程进度款（receipt_type=1） */
    private BigDecimal progressReceivedAmount;

    /** 汇总字段：已收质保金（receipt_type=2） */
    private BigDecimal warrantyReceivedAmount;

    /** 汇总字段：其他收款（receipt_type=3） */
    private BigDecimal otherReceivedAmount;

    /** 汇总字段：已开票金额（仅已开票状态，不含已作废） */
    private BigDecimal invoicedAmount;

    public Long getPaymentId() { return paymentId; }
    public void setPaymentId(Long paymentId) { this.paymentId = paymentId; }
    public String getPaymentNo() { return paymentNo; }
    public void setPaymentNo(String paymentNo) { this.paymentNo = paymentNo; }
    public Long getProjectId() { return projectId; }
    public void setProjectId(Long projectId) { this.projectId = projectId; }
    public Integer getPeriodNo() { return periodNo; }
    public void setPeriodNo(Integer periodNo) { this.periodNo = periodNo; }
    public String getReceiptType() { return receiptType; }
    public void setReceiptType(String receiptType) { this.receiptType = receiptType; }
    public BigDecimal getAmount() { return amount; }
    public void setAmount(BigDecimal amount) { this.amount = amount; }
    public Date getPaymentDate() { return paymentDate; }
    public void setPaymentDate(Date paymentDate) { this.paymentDate = paymentDate; }
    public String getPayer() { return payer; }
    public void setPayer(String payer) { this.payer = payer; }
    public String getVoucherUrls() { return voucherUrls; }
    public void setVoucherUrls(String voucherUrls) { this.voucherUrls = voucherUrls; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public String getProjectName() { return projectName; }
    public void setProjectName(String projectName) { this.projectName = projectName; }
    public String getProjectNo() { return projectNo; }
    public void setProjectNo(String projectNo) { this.projectNo = projectNo; }
    public BigDecimal getContractAmount() { return contractAmount; }
    public void setContractAmount(BigDecimal contractAmount) { this.contractAmount = contractAmount; }
    public BigDecimal getSettlementAmount() { return settlementAmount; }
    public void setSettlementAmount(BigDecimal settlementAmount) { this.settlementAmount = settlementAmount; }
    public BigDecimal getWarrantyAmount() { return warrantyAmount; }
    public void setWarrantyAmount(BigDecimal warrantyAmount) { this.warrantyAmount = warrantyAmount; }
    public BigDecimal getWarrantyPercent() { return warrantyPercent; }
    public void setWarrantyPercent(BigDecimal warrantyPercent) { this.warrantyPercent = warrantyPercent; }
    public Date getWarrantyEndDate() { return warrantyEndDate; }
    public void setWarrantyEndDate(Date warrantyEndDate) { this.warrantyEndDate = warrantyEndDate; }
    public BigDecimal getProgressReceivedAmount() { return progressReceivedAmount; }
    public void setProgressReceivedAmount(BigDecimal progressReceivedAmount) { this.progressReceivedAmount = progressReceivedAmount; }
    public BigDecimal getWarrantyReceivedAmount() { return warrantyReceivedAmount; }
    public void setWarrantyReceivedAmount(BigDecimal warrantyReceivedAmount) { this.warrantyReceivedAmount = warrantyReceivedAmount; }
    public BigDecimal getOtherReceivedAmount() { return otherReceivedAmount; }
    public void setOtherReceivedAmount(BigDecimal otherReceivedAmount) { this.otherReceivedAmount = otherReceivedAmount; }
    public BigDecimal getReceivedAmount() { return receivedAmount; }
    public void setReceivedAmount(BigDecimal receivedAmount) { this.receivedAmount = receivedAmount; }
    public BigDecimal getInvoicedAmount() { return invoicedAmount; }
    public void setInvoicedAmount(BigDecimal invoicedAmount) { this.invoicedAmount = invoicedAmount; }
}
