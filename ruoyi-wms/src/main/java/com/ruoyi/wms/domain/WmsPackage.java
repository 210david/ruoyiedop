package com.ruoyi.wms.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 包装台账对象 wms_package
 *
 * @author ruoyi
 */
public class WmsPackage extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 包装ID */
    private Long packageId;

    /** 包装单号 */
    @Excel(name = "包装单号")
    private String packageCode;

    /** 关联出库单号 */
    @Excel(name = "关联出库单号")
    private String outboundNo;

    /** 产品名称 */
    @Excel(name = "产品名称")
    private String materialName;

    /** 批次号 */
    @Excel(name = "批次号")
    private String batchNo;

    /** 包装规格（如25kg/袋） */
    @Excel(name = "包装规格")
    private String packageSpec;

    /** 包装件数 */
    @Excel(name = "包装件数")
    private Integer packageQty;

    /** 包装物类型（字典 wms_package_type） */
    @Excel(name = "包装物类型", readConverterExp = "1=编织袋,2=吨袋,3=纸箱,4=托盘,5=缠绕膜,6=其他")
    private String packageType;

    /** 总重量(kg) */
    @Excel(name = "总重量(kg)")
    private BigDecimal totalWeight;

    /** 包装人 */
    @Excel(name = "包装人")
    private String packagePerson;

    /** 包装时间 */
    @Excel(name = "包装时间", dateFormat = "yyyy-MM-dd HH:mm")
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm")
    private Date packageTime;

    /** 删除标志 */
    private String delFlag;

    public Long getPackageId() { return packageId; }
    public void setPackageId(Long packageId) { this.packageId = packageId; }
    public String getPackageCode() { return packageCode; }
    public void setPackageCode(String packageCode) { this.packageCode = packageCode; }
    public String getOutboundNo() { return outboundNo; }
    public void setOutboundNo(String outboundNo) { this.outboundNo = outboundNo; }
    public String getMaterialName() { return materialName; }
    public void setMaterialName(String materialName) { this.materialName = materialName; }
    public String getBatchNo() { return batchNo; }
    public void setBatchNo(String batchNo) { this.batchNo = batchNo; }
    public String getPackageSpec() { return packageSpec; }
    public void setPackageSpec(String packageSpec) { this.packageSpec = packageSpec; }
    public Integer getPackageQty() { return packageQty; }
    public void setPackageQty(Integer packageQty) { this.packageQty = packageQty; }
    public String getPackageType() { return packageType; }
    public void setPackageType(String packageType) { this.packageType = packageType; }
    public BigDecimal getTotalWeight() { return totalWeight; }
    public void setTotalWeight(BigDecimal totalWeight) { this.totalWeight = totalWeight; }
    public String getPackagePerson() { return packagePerson; }
    public void setPackagePerson(String packagePerson) { this.packagePerson = packagePerson; }
    public Date getPackageTime() { return packageTime; }
    public void setPackageTime(Date packageTime) { this.packageTime = packageTime; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
