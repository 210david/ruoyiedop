package com.ruoyi.mk.domain.billing;

import java.math.BigDecimal;
import java.util.List;

/** 供应商付款请求体（一笔款核销多张进货单） */
public class SupplierPaymentRequest
{
    private Long supplierId;
    private BigDecimal payAmount;
    private String payAccount;
    private String remark;
    /** 核销明细：apId=进货行应付ID，writeOffAmt=本次核销金额 */
    private List<WriteOffItem> items;

    public Long getSupplierId() { return supplierId; }
    public void setSupplierId(Long supplierId) { this.supplierId = supplierId; }
    public BigDecimal getPayAmount() { return payAmount; }
    public void setPayAmount(BigDecimal payAmount) { this.payAmount = payAmount; }
    public String getPayAccount() { return payAccount; }
    public void setPayAccount(String payAccount) { this.payAccount = payAccount; }
    public String getRemark() { return remark; }
    public void setRemark(String remark) { this.remark = remark; }
    public List<WriteOffItem> getItems() { return items; }
    public void setItems(List<WriteOffItem> items) { this.items = items; }

    public static class WriteOffItem
    {
        private Long apId;
        private BigDecimal writeOffAmt;
        public Long getApId() { return apId; }
        public void setApId(Long apId) { this.apId = apId; }
        public BigDecimal getWriteOffAmt() { return writeOffAmt; }
        public void setWriteOffAmt(BigDecimal writeOffAmt) { this.writeOffAmt = writeOffAmt; }
    }
}
