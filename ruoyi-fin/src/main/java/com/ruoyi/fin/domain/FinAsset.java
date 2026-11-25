package com.ruoyi.fin.domain;

import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

import java.math.BigDecimal;
import java.util.Date;

/**
 * 财务固定资产 fin_asset
 *
 * <p>【折旧联动】月折旧额与资产净值由 Service 层按规则自动计算：
 * 月折旧额 = 原值 × (1 - 残值率%) / 使用年限 / 12（年限平均法），
 * 资产净值 = 原值 - 累计折旧，均为插入/更新时刷新。</p>
 *
 * @author ruoyi
 */
public class FinAsset extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 状态：在用 */
    public static final String STATUS_IN_USE = "0";

    /** 资产ID */
    private Long assetId;

    /** 资产编号 */
    @Excel(name = "资产编号")
    private String assetCode;

    /** 资产名称 */
    @Excel(name = "资产名称")
    private String assetName;

    /** 资产分类（字典 fin_asset_category） */
    @Excel(name = "资产分类", readConverterExp = "1=房屋建筑物,2=机器设备,3=运输工具,4=电子设备,5=办公家具,9=其他")
    private String category;

    /** 规格型号 */
    @Excel(name = "规格型号")
    private String specModel;

    /** 资产来源（字典 fin_asset_source） */
    @Excel(name = "资产来源", readConverterExp = "1=购入,2=自建,3=调入,4=投资转入,9=其他")
    private String source;

    /** 购置日期 */
    @Excel(name = "购置日期", dateFormat = "yyyy-MM-dd")
    private Date purchaseDate;

    /** 资产原值 */
    @Excel(name = "资产原值")
    private BigDecimal originalValue;

    /** 预计残值率(%) */
    @Excel(name = "预计残值率(%)")
    private BigDecimal salvageRate;

    /** 预计使用年限(年) */
    @Excel(name = "预计使用年限(年)")
    private Integer usefulLife;

    /** 折旧方法（字典 fin_dep_method） */
    @Excel(name = "折旧方法", readConverterExp = "1=年限平均法,2=工作量法,3=双倍余额递减法,4=年数总和法")
    private String depMethod;

    /** 开始折旧日期 */
    @Excel(name = "开始折旧日期", dateFormat = "yyyy-MM-dd")
    private Date depStartDate;

    /** 月折旧额（系统自动计算） */
    @Excel(name = "月折旧额")
    private BigDecimal monthlyDep;

    /** 累计折旧 */
    @Excel(name = "累计折旧")
    private BigDecimal accumulatedDep;

    /** 资产净值（系统自动计算） */
    @Excel(name = "资产净值")
    private BigDecimal netValue;

    /** 使用部门 */
    @Excel(name = "使用部门")
    private String useDept;

    /** 使用人/保管人 */
    @Excel(name = "使用人")
    private String keeper;

    /** 存放地点 */
    @Excel(name = "存放地点")
    private String location;

    /** 发票号 */
    @Excel(name = "发票号")
    private String invoiceNo;

    /** 资产状态（字典 fin_asset_status） */
    @Excel(name = "资产状态", readConverterExp = "0=在用,1=闲置,2=维修中,3=报废,4=处置")
    private String status;

    /** 删除标志 */
    private String delFlag;

    public Long getAssetId() { return assetId; }
    public void setAssetId(Long assetId) { this.assetId = assetId; }

    public String getAssetCode() { return assetCode; }
    public void setAssetCode(String assetCode) { this.assetCode = assetCode; }

    public String getAssetName() { return assetName; }
    public void setAssetName(String assetName) { this.assetName = assetName; }

    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }

    public String getSpecModel() { return specModel; }
    public void setSpecModel(String specModel) { this.specModel = specModel; }

    public String getSource() { return source; }
    public void setSource(String source) { this.source = source; }

    public Date getPurchaseDate() { return purchaseDate; }
    public void setPurchaseDate(Date purchaseDate) { this.purchaseDate = purchaseDate; }

    public BigDecimal getOriginalValue() { return originalValue; }
    public void setOriginalValue(BigDecimal originalValue) { this.originalValue = originalValue; }

    public BigDecimal getSalvageRate() { return salvageRate; }
    public void setSalvageRate(BigDecimal salvageRate) { this.salvageRate = salvageRate; }

    public Integer getUsefulLife() { return usefulLife; }
    public void setUsefulLife(Integer usefulLife) { this.usefulLife = usefulLife; }

    public String getDepMethod() { return depMethod; }
    public void setDepMethod(String depMethod) { this.depMethod = depMethod; }

    public Date getDepStartDate() { return depStartDate; }
    public void setDepStartDate(Date depStartDate) { this.depStartDate = depStartDate; }

    public BigDecimal getMonthlyDep() { return monthlyDep; }
    public void setMonthlyDep(BigDecimal monthlyDep) { this.monthlyDep = monthlyDep; }

    public BigDecimal getAccumulatedDep() { return accumulatedDep; }
    public void setAccumulatedDep(BigDecimal accumulatedDep) { this.accumulatedDep = accumulatedDep; }

    public BigDecimal getNetValue() { return netValue; }
    public void setNetValue(BigDecimal netValue) { this.netValue = netValue; }

    public String getUseDept() { return useDept; }
    public void setUseDept(String useDept) { this.useDept = useDept; }

    public String getKeeper() { return keeper; }
    public void setKeeper(String keeper) { this.keeper = keeper; }

    public String getLocation() { return location; }
    public void setLocation(String location) { this.location = location; }

    public String getInvoiceNo() { return invoiceNo; }
    public void setInvoiceNo(String invoiceNo) { this.invoiceNo = invoiceNo; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
