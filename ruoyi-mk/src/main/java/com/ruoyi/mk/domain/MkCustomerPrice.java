package com.ruoyi.mk.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 客户商品价格 mk_customer_price
 * 客户×商品默认价（方案B：下单带出默认价，改价自动回写）。
 *
 * @author ruoyi
 */
public class MkCustomerPrice extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 价格ID */
    private Long priceId;

    /** 客户ID */
    @Excel(name = "客户ID")
    private Long customerId;

    /** 客户名称（联查） */
    @Excel(name = "客户名称")
    private String customerName;

    /** 商品ID */
    @Excel(name = "商品ID")
    private Long materialId;

    /** 商品名称（联查） */
    @Excel(name = "商品名称")
    private String materialName;

    /** 商品编码（联查） */
    @Excel(name = "商品编码")
    private String materialCode;

    /** 规格型号（联查） */
    @Excel(name = "规格")
    private String specModel;

    /** 单位（联查） */
    @Excel(name = "单位")
    private String unit;

    /** 默认单价 */
    @Excel(name = "默认单价")
    private BigDecimal defaultPrice;

    /** 生效日期 */
    @Excel(name = "生效日期", width = 30, dateFormat = "yyyy-MM-dd")
    @JsonFormat(pattern = "yyyy-MM-dd")
    private Date effectiveDate;

    /** 价格锁定（0未锁 1锁定） */
    @Excel(name = "价格锁定")
    private String priceLocked;

    /** 状态（0正常 1停用） */
    private String status;

    /** 删除标志 */
    private String delFlag;

    public Long getPriceId() { return priceId; }
    public void setPriceId(Long priceId) { this.priceId = priceId; }

    public Long getCustomerId() { return customerId; }
    public void setCustomerId(Long customerId) { this.customerId = customerId; }

    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }

    public Long getMaterialId() { return materialId; }
    public void setMaterialId(Long materialId) { this.materialId = materialId; }

    public String getMaterialName() { return materialName; }
    public void setMaterialName(String materialName) { this.materialName = materialName; }

    public String getMaterialCode() { return materialCode; }
    public void setMaterialCode(String materialCode) { this.materialCode = materialCode; }

    public String getSpecModel() { return specModel; }
    public void setSpecModel(String specModel) { this.specModel = specModel; }

    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }

    public BigDecimal getDefaultPrice() { return defaultPrice; }
    public void setDefaultPrice(BigDecimal defaultPrice) { this.defaultPrice = defaultPrice; }

    public Date getEffectiveDate() { return effectiveDate; }
    public void setEffectiveDate(Date effectiveDate) { this.effectiveDate = effectiveDate; }

    public String getPriceLocked() { return priceLocked; }
    public void setPriceLocked(String priceLocked) { this.priceLocked = priceLocked; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
