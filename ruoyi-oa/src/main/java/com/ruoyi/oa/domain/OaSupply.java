package com.ruoyi.oa.domain;

import java.math.BigDecimal;
import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotBlank;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 办公用品台账对象 biz_oa_supply
 */
public class OaSupply extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long supplyId;

    @Excel(name = "用品编号")
    private String supplyCode;

    @NotBlank(message = "用品名称不能为空")
    @Excel(name = "用品名称")
    private String supplyName;

    @Excel(name = "用品分类", dictType = "oa_supply_type")
    private String supplyType;

    @Excel(name = "规格型号")
    private String spec;

    @Excel(name = "计量单位")
    private String unit;

    @Excel(name = "库存数量")
    private Integer totalQty;

    @Excel(name = "预警数量")
    private Integer warnQty;

    @Excel(name = "单价")
    private BigDecimal price;

    @Excel(name = "存放位置")
    private String location;

    @Excel(name = "保管人")
    private String keeperName;

    @Excel(name = "状态", dictType = "oa_supply_status")
    private String status;

    private String attachment;

    private String delFlag;

    public Long getSupplyId() { return supplyId; }
    public void setSupplyId(Long supplyId) { this.supplyId = supplyId; }
    public String getSupplyCode() { return supplyCode; }
    public void setSupplyCode(String supplyCode) { this.supplyCode = supplyCode; }
    public String getSupplyName() { return supplyName; }
    public void setSupplyName(String supplyName) { this.supplyName = supplyName; }
    public String getSupplyType() { return supplyType; }
    public void setSupplyType(String supplyType) { this.supplyType = supplyType; }
    public String getSpec() { return spec; }
    public void setSpec(String spec) { this.spec = spec; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public Integer getTotalQty() { return totalQty; }
    public void setTotalQty(Integer totalQty) { this.totalQty = totalQty; }
    public Integer getWarnQty() { return warnQty; }
    public void setWarnQty(Integer warnQty) { this.warnQty = warnQty; }
    public BigDecimal getPrice() { return price; }
    public void setPrice(BigDecimal price) { this.price = price; }
    public String getLocation() { return location; }
    public void setLocation(String location) { this.location = location; }
    public String getKeeperName() { return keeperName; }
    public void setKeeperName(String keeperName) { this.keeperName = keeperName; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getAttachment() { return attachment; }
    public void setAttachment(String attachment) { this.attachment = attachment; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
