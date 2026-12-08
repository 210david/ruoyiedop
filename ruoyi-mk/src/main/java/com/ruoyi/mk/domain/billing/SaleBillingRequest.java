package com.ruoyi.mk.domain.billing;

import java.math.BigDecimal;
import java.util.List;

/**
 * 销售开单（一步式）请求体
 * 选客户 → 选商品填数量 → 保存 → 自动生成订单+出库单并完成库存扣减 → 价格回写。
 *
 * @author ruoyi
 */
public class SaleBillingRequest
{
    /** 客户ID */
    private Long customerId;

    /** 发货仓库ID（成品库） */
    private Long warehouseId;

    /** 结算方式（0现结 1账期），默认现结 */
    private String settleType;

    /** 备注/摘要 */
    private String remark;

    /** 明细 */
    private List<BillingItem> items;

    public Long getCustomerId() { return customerId; }
    public void setCustomerId(Long customerId) { this.customerId = customerId; }
    public Long getWarehouseId() { return warehouseId; }
    public void setWarehouseId(Long warehouseId) { this.warehouseId = warehouseId; }
    public String getSettleType() { return settleType; }
    public void setSettleType(String settleType) { this.settleType = settleType; }
    public String getRemark() { return remark; }
    public void setRemark(String remark) { this.remark = remark; }
    public List<BillingItem> getItems() { return items; }
    public void setItems(List<BillingItem> items) { this.items = items; }

    /** 开单明细 */
    public static class BillingItem
    {
        /** 商品ID */
        private Long materialId;
        /** 数量（支持小数：辅助计量单位折算） */
        private BigDecimal quantity;
        /** 单价（前端带出的默认价，可改） */
        private BigDecimal unitPrice;
        /** 明细备注（打印到销货清单备注列） */
        private String remark;

        public Long getMaterialId() { return materialId; }
        public void setMaterialId(Long materialId) { this.materialId = materialId; }
        public BigDecimal getQuantity() { return quantity; }
        public void setQuantity(BigDecimal quantity) { this.quantity = quantity; }
        public BigDecimal getUnitPrice() { return unitPrice; }
        public void setUnitPrice(BigDecimal unitPrice) { this.unitPrice = unitPrice; }
        public String getRemark() { return remark; }
        public void setRemark(String remark) { this.remark = remark; }
    }
}
