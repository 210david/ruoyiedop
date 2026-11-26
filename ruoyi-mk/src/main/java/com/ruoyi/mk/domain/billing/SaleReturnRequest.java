package com.ruoyi.mk.domain.billing;

import java.math.BigDecimal;
import java.util.List;

/** 销售退货（一步式）请求体 */
public class SaleReturnRequest
{
    /** 退货单号（服务端生成后回填） */
    private String returnNo;
    /** 退货总金额（服务端计算后回填） */
    private java.math.BigDecimal returnAmount;
    private Long customerId;
    private Long warehouseId;
    private String returnReason;
    private String settleStatus;
    private String remark;
    private String createBy;
    public String getCreateBy() { return createBy; }
    public void setCreateBy(String createBy) { this.createBy = createBy; }

    private List<ReturnItem> items;

    public String getReturnNo() { return returnNo; }
    public void setReturnNo(String returnNo) { this.returnNo = returnNo; }
    public java.math.BigDecimal getReturnAmount() { return returnAmount; }
    public void setReturnAmount(java.math.BigDecimal returnAmount) { this.returnAmount = returnAmount; }
    public Long getCustomerId() { return customerId; }
    public void setCustomerId(Long customerId) { this.customerId = customerId; }
    public Long getWarehouseId() { return warehouseId; }
    public void setWarehouseId(Long warehouseId) { this.warehouseId = warehouseId; }
    public String getReturnReason() { return returnReason; }
    public void setReturnReason(String returnReason) { this.returnReason = returnReason; }
    public String getSettleStatus() { return settleStatus; }
    public void setSettleStatus(String settleStatus) { this.settleStatus = settleStatus; }
    public String getRemark() { return remark; }
    public void setRemark(String remark) { this.remark = remark; }
    public List<ReturnItem> getItems() { return items; }
    public void setItems(List<ReturnItem> items) { this.items = items; }

    public static class ReturnItem
    {
        private Long materialId;
        private Integer quantity;
        private BigDecimal unitPrice;
        /** 0商品行 1费用行（运费等，quantity无效） */
        private String isFee;
        private String feeName;
        public Long getMaterialId() { return materialId; }
        public void setMaterialId(Long materialId) { this.materialId = materialId; }
        public Integer getQuantity() { return quantity; }
        public void setQuantity(Integer quantity) { this.quantity = quantity; }
        public BigDecimal getUnitPrice() { return unitPrice; }
        public void setUnitPrice(BigDecimal unitPrice) { this.unitPrice = unitPrice; }
        public String getIsFee() { return isFee; }
        public void setIsFee(String isFee) { this.isFee = isFee; }
        public String getFeeName() { return feeName; }
        public void setFeeName(String feeName) { this.feeName = feeName; }
    }
}
