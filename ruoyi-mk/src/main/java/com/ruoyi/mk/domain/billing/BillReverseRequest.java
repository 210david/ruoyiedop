package com.ruoyi.mk.domain.billing;

import java.math.BigDecimal;

/** 冲红请求体（原单号 + 冲红原因） */
public class BillReverseRequest
{
    /** 业务类型：sale_billing / sale_return / sale_exchange（采购订单冲红在采购订单管理内实现） */
    private String bizType;
    /** 原单号 */
    private String origNo;
    /** 冲红原因（必填） */
    private String reverseReason;

    public String getBizType() { return bizType; }
    public void setBizType(String bizType) { this.bizType = bizType; }
    public String getOrigNo() { return origNo; }
    public void setOrigNo(String origNo) { this.origNo = origNo; }
    public String getReverseReason() { return reverseReason; }
    public void setReverseReason(String reverseReason) { this.reverseReason = reverseReason; }
}
