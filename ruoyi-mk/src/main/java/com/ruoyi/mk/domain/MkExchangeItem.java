package com.ruoyi.mk.domain;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * 销售换货明细对象 mk_exchange_item
 *
 * @author ruoyi
 */
public class MkExchangeItem implements Serializable
{
    private static final long serialVersionUID = 1L;

    /** 明细ID */
    private Long itemId;

    /** 换货ID */
    private Long exchangeId;

    /** 订单明细ID */
    private Long orderItemId;

    /** 商品名称 */
    private String productName;

    /** 规格型号 */
    private String productSpec;

    /** 单位 */
    private String unit;

    /** 订单数量 */
    private BigDecimal orderQty;

    /** 换货数量 */
    private BigDecimal exchangeQty;

    /** 换货原因 */
    private String exchangeReason;

    /** 删除标志 */
    private String delFlag;

    public Long getItemId() { return itemId; }
    public void setItemId(Long itemId) { this.itemId = itemId; }
    public Long getExchangeId() { return exchangeId; }
    public void setExchangeId(Long exchangeId) { this.exchangeId = exchangeId; }
    public Long getOrderItemId() { return orderItemId; }
    public void setOrderItemId(Long orderItemId) { this.orderItemId = orderItemId; }
    public String getProductName() { return productName; }
    public void setProductName(String productName) { this.productName = productName; }
    public String getProductSpec() { return productSpec; }
    public void setProductSpec(String productSpec) { this.productSpec = productSpec; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public BigDecimal getOrderQty() { return orderQty; }
    public void setOrderQty(BigDecimal orderQty) { this.orderQty = orderQty; }
    public BigDecimal getExchangeQty() { return exchangeQty; }
    public void setExchangeQty(BigDecimal exchangeQty) { this.exchangeQty = exchangeQty; }
    public String getExchangeReason() { return exchangeReason; }
    public void setExchangeReason(String exchangeReason) { this.exchangeReason = exchangeReason; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
