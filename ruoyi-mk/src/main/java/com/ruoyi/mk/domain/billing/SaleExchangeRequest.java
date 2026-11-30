package com.ruoyi.mk.domain.billing;

import java.math.BigDecimal;
import java.util.List;

/** 销售换货（一步式）请求体 */
public class SaleExchangeRequest
{
    private String exchangeNo;
    private java.math.BigDecimal outAmount;
    private java.math.BigDecimal inAmount;
    private java.math.BigDecimal diffAmount;
    private Long exchangeId;
    private Long customerId;
    private String orderNo;
    private Long outWarehouseId;
    private Long inWarehouseId;
    private String summary;
    private String createBy;
    public String getCreateBy() { return createBy; }
    public void setCreateBy(String createBy) { this.createBy = createBy; }
    public Long getExchangeId() { return exchangeId; }
    public void setExchangeId(Long exchangeId) { this.exchangeId = exchangeId; }
    public String getOrderNo() { return orderNo; }
    public void setOrderNo(String orderNo) { this.orderNo = orderNo; }

    private List<ExchangeItem> outItems;
    private List<ExchangeItem> inItems;

    public String getExchangeNo() { return exchangeNo; }
    public void setExchangeNo(String exchangeNo) { this.exchangeNo = exchangeNo; }
    public java.math.BigDecimal getOutAmount() { return outAmount; }
    public void setOutAmount(java.math.BigDecimal outAmount) { this.outAmount = outAmount; }
    public java.math.BigDecimal getInAmount() { return inAmount; }
    public void setInAmount(java.math.BigDecimal inAmount) { this.inAmount = inAmount; }
    public java.math.BigDecimal getDiffAmount() { return diffAmount; }
    public void setDiffAmount(java.math.BigDecimal diffAmount) { this.diffAmount = diffAmount; }
    public Long getCustomerId() { return customerId; }
    public void setCustomerId(Long customerId) { this.customerId = customerId; }
    public Long getOutWarehouseId() { return outWarehouseId; }
    public void setOutWarehouseId(Long outWarehouseId) { this.outWarehouseId = outWarehouseId; }
    public Long getInWarehouseId() { return inWarehouseId; }
    public void setInWarehouseId(Long inWarehouseId) { this.inWarehouseId = inWarehouseId; }
    public String getSummary() { return summary; }
    public void setSummary(String summary) { this.summary = summary; }
    public List<ExchangeItem> getOutItems() { return outItems; }
    public void setOutItems(List<ExchangeItem> outItems) { this.outItems = outItems; }
    public List<ExchangeItem> getInItems() { return inItems; }
    public void setInItems(List<ExchangeItem> inItems) { this.inItems = inItems; }

    public static class ExchangeItem
    {
        private Long materialId;
        private Integer quantity;
        private BigDecimal unitPrice;
        public Long getMaterialId() { return materialId; }
        public void setMaterialId(Long materialId) { this.materialId = materialId; }
        public Integer getQuantity() { return quantity; }
        public void setQuantity(Integer quantity) { this.quantity = quantity; }
        public BigDecimal getUnitPrice() { return unitPrice; }
        public void setUnitPrice(BigDecimal unitPrice) { this.unitPrice = unitPrice; }
    }
}
