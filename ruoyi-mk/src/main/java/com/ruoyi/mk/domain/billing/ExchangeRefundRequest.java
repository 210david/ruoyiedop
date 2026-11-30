package com.ruoyi.mk.domain.billing;

import java.math.BigDecimal;

/**
 * 换货差额退款请求
 */
public class ExchangeRefundRequest
{
    /** 换货单ID */
    private Long exchangeId;

    /** 退款金额 */
    private BigDecimal refundAmount;

    /** 退款日期（yyyy-MM-dd） */
    private String refundDate;

    /** 退款方式 */
    private String paymentMethod;

    /** 退款账户 */
    private String bankAccount;

    /** 凭证 */
    private String receiptAttachment;

    /** 备注 */
    private String remark;

    public Long getExchangeId() { return exchangeId; }
    public void setExchangeId(Long exchangeId) { this.exchangeId = exchangeId; }
    public BigDecimal getRefundAmount() { return refundAmount; }
    public void setRefundAmount(BigDecimal refundAmount) { this.refundAmount = refundAmount; }
    public String getRefundDate() { return refundDate; }
    public void setRefundDate(String refundDate) { this.refundDate = refundDate; }
    public String getPaymentMethod() { return paymentMethod; }
    public void setPaymentMethod(String paymentMethod) { this.paymentMethod = paymentMethod; }
    public String getBankAccount() { return bankAccount; }
    public void setBankAccount(String bankAccount) { this.bankAccount = bankAccount; }
    public String getReceiptAttachment() { return receiptAttachment; }
    public void setReceiptAttachment(String receiptAttachment) { this.receiptAttachment = receiptAttachment; }
    public String getRemark() { return remark; }
    public void setRemark(String remark) { this.remark = remark; }
}
