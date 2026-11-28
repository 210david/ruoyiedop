package com.ruoyi.pms.domain;

import java.math.BigDecimal;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 采购换货明细对象 pms_exchange_item
 *
 * @author ruoyi
 */
public class PmsExchangeItem extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 明细ID */
    private Long itemId;

    /** 换货ID */
    private Long exchangeId;

    /** 物料ID */
    private Long materialId;

    /** 物料编码（冗余） */
    private String materialCode;

    /** 物料名称（冗余） */
    private String materialName;

    /** 规格型号（冗余） */
    private String specModel;

    /** 单位（冗余） */
    private String unit;

    /** 换货数量 */
    private BigDecimal exchangeQty;

    /** 换货原因 */
    private String exchangeReason;

    public Long getItemId() { return itemId; }
    public void setItemId(Long itemId) { this.itemId = itemId; }
    public Long getExchangeId() { return exchangeId; }
    public void setExchangeId(Long exchangeId) { this.exchangeId = exchangeId; }
    public Long getMaterialId() { return materialId; }
    public void setMaterialId(Long materialId) { this.materialId = materialId; }
    public String getMaterialCode() { return materialCode; }
    public void setMaterialCode(String materialCode) { this.materialCode = materialCode; }
    public String getMaterialName() { return materialName; }
    public void setMaterialName(String materialName) { this.materialName = materialName; }
    public String getSpecModel() { return specModel; }
    public void setSpecModel(String specModel) { this.specModel = specModel; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public BigDecimal getExchangeQty() { return exchangeQty; }
    public void setExchangeQty(BigDecimal exchangeQty) { this.exchangeQty = exchangeQty; }
    public String getExchangeReason() { return exchangeReason; }
    public void setExchangeReason(String exchangeReason) { this.exchangeReason = exchangeReason; }
}
