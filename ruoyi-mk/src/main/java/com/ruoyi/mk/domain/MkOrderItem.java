package com.ruoyi.mk.domain;

import java.math.BigDecimal;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 订单明细 mk_order_item
 *
 * @author ruoyi
 */
public class MkOrderItem extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 明细ID */
    private Long itemId;

    /** 订单ID */
    private Long orderId;

    /** 行号 */
    @Excel(name = "行号")
    private Integer lineNo;

    /** 商品ID */
    @Excel(name = "商品ID")
    private Long materialId;

    /** 商品编码 */
    @Excel(name = "商品编码")
    private String materialCode;

    /** 商品名称 */
    @Excel(name = "商品名称")
    private String productName;

    /** 规格型号 */
    @Excel(name = "规格型号")
    private String productSpec;

    /** 单位 */
    @Excel(name = "单位", dictType = "wms_unit")
    private String unit;

    /** 数量（支持小数：辅助计量单位折算，如 0.45kg） */
    @Excel(name = "数量")
    private BigDecimal quantity;

    /** 已发货数量 */
    @Excel(name = "已发货数量")
    private BigDecimal shippedQty;

    /** 单价 */
    @Excel(name = "单价")
    private BigDecimal unitPrice;

    /** 小计 */
    @Excel(name = "小计")
    private BigDecimal subtotal;

    /** 发货仓库ID（开单出库时按明细选择，默认一楼成品库；开单阶段为空） */
    private Long warehouseId;

    /** 本次发货数量（非持久化，仅用于前端传入） */
    private BigDecimal deliverQty;

    public Long getItemId() { return itemId; }
    public void setItemId(Long itemId) { this.itemId = itemId; }
    public Long getOrderId() { return orderId; }
    public void setOrderId(Long orderId) { this.orderId = orderId; }
    public Integer getLineNo() { return lineNo; }
    public void setLineNo(Integer lineNo) { this.lineNo = lineNo; }
    public Long getMaterialId() { return materialId; }
    public void setMaterialId(Long materialId) { this.materialId = materialId; }
    public String getMaterialCode() { return materialCode; }
    public void setMaterialCode(String materialCode) { this.materialCode = materialCode; }
    public String getProductName() { return productName; }
    public void setProductName(String productName) { this.productName = productName; }
    public String getProductSpec() { return productSpec; }
    public void setProductSpec(String productSpec) { this.productSpec = productSpec; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public BigDecimal getQuantity() { return quantity; }
    public void setQuantity(BigDecimal quantity) { this.quantity = quantity; }
    public BigDecimal getShippedQty() { return shippedQty; }
    public void setShippedQty(BigDecimal shippedQty) { this.shippedQty = shippedQty; }
    public BigDecimal getUnitPrice() { return unitPrice; }
    public void setUnitPrice(BigDecimal unitPrice) { this.unitPrice = unitPrice; }
    public BigDecimal getSubtotal() { return subtotal; }
    public void setSubtotal(BigDecimal subtotal) { this.subtotal = subtotal; }
    public Long getWarehouseId() { return warehouseId; }
    public void setWarehouseId(Long warehouseId) { this.warehouseId = warehouseId; }
    public BigDecimal getDeliverQty() { return deliverQty; }
    public void setDeliverQty(BigDecimal deliverQty) { this.deliverQty = deliverQty; }
}
