package com.ruoyi.mms.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 用具台账对象 mms_tool
 *
 * @author ruoyi
 */
public class MmsTool extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long toolId;

    @Excel(name = "用具编号")
    private String toolCode;

    @Excel(name = "用具名称")
    private String toolName;

    /** 用具分类（字典 mms_tool_category） */
    @Excel(name = "用具分类", readConverterExp = "1=生产用具,2=计量器具,3=安全防护,4=办公用具,5=其他")
    private String category;

    @Excel(name = "规格型号")
    private String spec;

    @Excel(name = "单位")
    private String unit;

    @Excel(name = "数量")
    private Integer totalQty;

    /** 用具状态（字典 mms_tool_status） */
    @Excel(name = "用具状态", readConverterExp = "1=在用,2=闲置,3=维修中,4=报废")
    private String status;

    @Excel(name = "存放位置")
    private String keepLocation;

    @Excel(name = "保管人")
    private String keeper;

    @Excel(name = "购置日期", dateFormat = "yyyy-MM-dd")
    @JsonFormat(pattern = "yyyy-MM-dd")
    private Date purchaseDate;

    @Excel(name = "单价(元)")
    private BigDecimal price;

    private String delFlag;

    public Long getToolId() { return toolId; }
    public void setToolId(Long toolId) { this.toolId = toolId; }
    public String getToolCode() { return toolCode; }
    public void setToolCode(String toolCode) { this.toolCode = toolCode; }
    public String getToolName() { return toolName; }
    public void setToolName(String toolName) { this.toolName = toolName; }
    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }
    public String getSpec() { return spec; }
    public void setSpec(String spec) { this.spec = spec; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public Integer getTotalQty() { return totalQty; }
    public void setTotalQty(Integer totalQty) { this.totalQty = totalQty; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getKeepLocation() { return keepLocation; }
    public void setKeepLocation(String keepLocation) { this.keepLocation = keepLocation; }
    public String getKeeper() { return keeper; }
    public void setKeeper(String keeper) { this.keeper = keeper; }
    public Date getPurchaseDate() { return purchaseDate; }
    public void setPurchaseDate(Date purchaseDate) { this.purchaseDate = purchaseDate; }
    public BigDecimal getPrice() { return price; }
    public void setPrice(BigDecimal price) { this.price = price; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
