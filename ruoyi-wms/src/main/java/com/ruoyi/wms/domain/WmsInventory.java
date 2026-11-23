package com.ruoyi.wms.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 库存表 wms_inventory
 *
 * @author ruoyi
 */
public class WmsInventory extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 库存ID */
    private Long inventoryId;

    /** 物料ID */
    private Long materialId;

    /** 物料编码 */
    @Excel(name = "物料编码")
    private String materialCode;

    /** 物料名称 */
    @Excel(name = "物料名称")
    private String materialName;

    /** 规格型号 */
    @Excel(name = "规格型号")
    private String specModel;

    /** 计量单位 */
    @Excel(name = "单位", dictType = "wms_unit")
    private String unit;

    /** 仓库ID */
    private Long warehouseId;

    /** 仓库名称 */
    @Excel(name = "仓库")
    private String warehouseName;

    /** 库位ID */
    private Long locationId;

    /** 库位编码 */
    @Excel(name = "库位编码")
    private String locationCode;

    /** 库位名称 */
    @Excel(name = "库位")
    private String locationName;

    /** 库区名称 */
    @Excel(name = "库区")
    private String areaName;

    /** 内部批次号（效期管理物料收货时自动生成，批次维度统计键） */
    @Excel(name = "内部批次")
    private String batchNo;

    /** 生产日期 */
    @Excel(name = "生产日期", dateFormat = "yyyy-MM-dd")
    private Date productionDate;

    /** 有效期 */
    @Excel(name = "有效期", dateFormat = "yyyy-MM-dd")
    private Date expiryDate;

    /** 批次状态（关联food_batch：0待检 1合格 2冻结 3报废，非本表字段） */
    private String batchStatus;

    /** 供应商批次号（关联food_batch.ext_batch_code，非本表字段，仅追溯参考） */
    @Excel(name = "供应商批次")
    private String extBatchNo;

    /** 可用数量 */
    @Excel(name = "可用数量")
    private BigDecimal qty;

    /** 锁定数量 */
    @Excel(name = "锁定数量")
    private BigDecimal lockQty;

    /** 乐观锁版本号 */
    private Integer version;

    /** 删除标志 */
    private String delFlag;

    /** 仓库/库区/库位 联合模糊查询关键字 */
    private String locationKeyword;

    /** 库区ID（查询条件，用于按库区过滤库存） */
    private Long areaId;

    // ===== 库存金额（只读回填，不落库）=====
    // 【设计约束】wms_inventory 不新增任何金额列。财务已确认「WMS 只管数量，财务只管金额」的
    // 旁路设计（见 FinInventoryCost 类注释），金额由查询时回填，避免数量与金额两套生命周期错位。

    /** 结存金额（元） */
    @Excel(name = "结存金额(元)")
    @com.fasterxml.jackson.annotation.JsonInclude(com.fasterxml.jackson.annotation.JsonInclude.Include.NON_NULL)
    private BigDecimal amount;

    /** 金额来源：cost=成本台账（准）/ estimate=入库均价估算 / fallback=物料兜底价估算 */
    @Excel(name = "金额来源", readConverterExp = "cost=成本台账,estimate=均价估算,fallback=兜底估算")
    @com.fasterxml.jackson.annotation.JsonInclude(com.fasterxml.jackson.annotation.JsonInclude.Include.NON_NULL)
    private String amountSource;

    /** 计量单位成本（元）：cost 口径为不含税单位成本，其余为估算单价 */
    @Excel(name = "单位成本(元)")
    @com.fasterxml.jackson.annotation.JsonInclude(com.fasterxml.jackson.annotation.JsonInclude.Include.NON_NULL)
    private BigDecimal unitCost;

    /**
     * 金额来源编码常量
     */
    public static final String AMOUNT_SOURCE_COST = "cost";
    public static final String AMOUNT_SOURCE_ESTIMATE = "estimate";
    public static final String AMOUNT_SOURCE_FALLBACK = "fallback";

    public Long getInventoryId() { return inventoryId; }
    public void setInventoryId(Long inventoryId) { this.inventoryId = inventoryId; }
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
    public Long getWarehouseId() { return warehouseId; }
    public void setWarehouseId(Long warehouseId) { this.warehouseId = warehouseId; }
    public String getWarehouseName() { return warehouseName; }
    public void setWarehouseName(String warehouseName) { this.warehouseName = warehouseName; }
    public Long getLocationId() { return locationId; }
    public void setLocationId(Long locationId) { this.locationId = locationId; }
    public String getLocationCode() { return locationCode; }
    public void setLocationCode(String locationCode) { this.locationCode = locationCode; }
    public String getLocationName() { return locationName; }
    public void setLocationName(String locationName) { this.locationName = locationName; }
    public String getAreaName() { return areaName; }
    public void setAreaName(String areaName) { this.areaName = areaName; }
    public String getBatchNo() { return batchNo; }
    public void setBatchNo(String batchNo) { this.batchNo = batchNo; }
    public Date getProductionDate() { return productionDate; }
    public void setProductionDate(Date productionDate) { this.productionDate = productionDate; }
    public Date getExpiryDate() { return expiryDate; }
    public void setExpiryDate(Date expiryDate) { this.expiryDate = expiryDate; }
    public String getBatchStatus() { return batchStatus; }
    public void setBatchStatus(String batchStatus) { this.batchStatus = batchStatus; }
    public String getExtBatchNo() { return extBatchNo; }
    public void setExtBatchNo(String extBatchNo) { this.extBatchNo = extBatchNo; }
    public BigDecimal getQty() { return qty; }
    public void setQty(BigDecimal qty) { this.qty = qty; }
    public BigDecimal getLockQty() { return lockQty; }
    public void setLockQty(BigDecimal lockQty) { this.lockQty = lockQty; }
    public Integer getVersion() { return version; }
    public void setVersion(Integer version) { this.version = version; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public String getLocationKeyword() { return locationKeyword; }
    public void setLocationKeyword(String locationKeyword) { this.locationKeyword = locationKeyword; }
    public Long getAreaId() { return areaId; }
    public void setAreaId(Long areaId) { this.areaId = areaId; }
    public BigDecimal getAmount() { return amount; }
    public void setAmount(BigDecimal amount) { this.amount = amount; }
    public String getAmountSource() { return amountSource; }
    public void setAmountSource(String amountSource) { this.amountSource = amountSource; }
    public BigDecimal getUnitCost() { return unitCost; }
    public void setUnitCost(BigDecimal unitCost) { this.unitCost = unitCost; }
}
