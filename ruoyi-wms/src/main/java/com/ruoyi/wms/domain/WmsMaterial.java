package com.ruoyi.wms.domain;

import java.math.BigDecimal;
import java.util.List;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 物料主数据 wms_material
 *
 * @author ruoyi
 */
public class WmsMaterial extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 物料ID */
    private Long materialId;

    /** 物料编码 */
    @Excel(name = "物料编码")
    private String materialCode;

    /** 物料名称 */
    @Excel(name = "物料名称")
    private String materialName;

    /** 物料类型 */
    @Excel(name = "物料类型", dictType = "wms_material_type")
    private String materialType;

    /** 商品分类ID（成品销售分类，wms_goods_category） */
    private Long goodsCategoryId;

    /** 商品分类名称（联查展示用） */
    @Excel(name = "商品分类")
    private String goodsCategoryName;

    /** 基本条码（对应管家婆基本条码，成品常用） */
    @Excel(name = "基本条码")
    private String barcode;

    /** 规格型号 */
    @Excel(name = "规格型号")
    private String specModel;

    /** 默认皮重kg(卷芯/纸管)，称重打标净重=毛重-皮重 */
    @Excel(name = "默认皮重kg")
    private BigDecimal tareWeight;

    /** 参考长度m，随称重任务下发用于合格证打印 */
    @Excel(name = "参考长度m")
    private BigDecimal nominalLength;

    /** 基本计量单位 */
    @Excel(name = "计量单位", dictType = "wms_unit")
    private String unit;

    /** 辅助计量单位（如：件/箱），对标管家婆辅助计量单位 */
    @Excel(name = "辅助计量单位")
    private String auxUnit;

    /** 辅助单位换算率：1 辅助单位 = aux_rate × 基本单位数量（如 1件=24瓶 则 24） */
    @Excel(name = "辅助单位换算率")
    private BigDecimal auxRate;

    /** 保质期天数 */
    @Excel(name = "保质期天数")
    private Integer shelfLifeDays;

    /** 临期预警天数 */
    @Excel(name = "临期预警天数")
    private Integer expiryAlertDays;

    /** 效期管理（0否 1是） */
    @Excel(name = "效期管理", dictType = "sys_yes_no")
    private String isExpiryManage;

    /** 安全库存下限 */
    @Excel(name = "安全库存下限")
    private BigDecimal safetyStockMin;

    /** 安全库存上限 */
    @Excel(name = "安全库存上限")
    private BigDecimal safetyStockMax;

    /** 是否批次管理（0否 1是） */
    @Excel(name = "批次管理", dictType = "sys_yes_no")
    private String isBatchManage;

    /**
     * 计价参考成本价（不含税，元）
     *
     * <p>【用途限定】仅作为财务入库计价在「入库明细单价缺失」时的兜底价，
     * 不是采购价、也不是销售价。采购价见 pms_supplier_catalog.unit_price，
     * 销售价见 mk_price_policy，二者不在物料主数据维护。</p>
     *
     * <p>为 0 或 null 表示未维护兜底价，计价时仍按无价明细跳过。</p>
     */
    @Excel(name = "参考成本价(不含税)")
    private BigDecimal costPrice;

    /**
     * 商品默认售价（元）。
     *
     * <p>【用途限定】仅作为销售开单取价的兜底价：
     * 客户专属价（mk_customer_price）优先，未维护时回退本字段。</p>
     */
    @Excel(name = "默认售价")
    private BigDecimal salePrice;

    /** 状态（0正常 1停用） */
    @Excel(name = "状态", dictType = "sys_normal_disable")
    private String status;

    /** 删除标志 */
    private String delFlag;

    /** 物料类型列表（用于IN查询，如：半成品+成品） */
    private List<String> materialTypes;

    public Long getMaterialId() { return materialId; }
    public void setMaterialId(Long materialId) { this.materialId = materialId; }
    public String getMaterialCode() { return materialCode; }
    public void setMaterialCode(String materialCode) { this.materialCode = materialCode; }
    public String getMaterialName() { return materialName; }
    public void setMaterialName(String materialName) { this.materialName = materialName; }
    public String getMaterialType() { return materialType; }
    public void setMaterialType(String materialType) { this.materialType = materialType; }

    public Long getGoodsCategoryId() { return goodsCategoryId; }
    public void setGoodsCategoryId(Long goodsCategoryId) { this.goodsCategoryId = goodsCategoryId; }

    public String getGoodsCategoryName() { return goodsCategoryName; }
    public void setGoodsCategoryName(String goodsCategoryName) { this.goodsCategoryName = goodsCategoryName; }
    public String getBarcode() { return barcode; }
    public void setBarcode(String barcode) { this.barcode = barcode; }
    public String getSpecModel() { return specModel; }
    public void setSpecModel(String specModel) { this.specModel = specModel; }
    public BigDecimal getTareWeight() { return tareWeight; }
    public void setTareWeight(BigDecimal tareWeight) { this.tareWeight = tareWeight; }
    public BigDecimal getNominalLength() { return nominalLength; }
    public void setNominalLength(BigDecimal nominalLength) { this.nominalLength = nominalLength; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public String getAuxUnit() { return auxUnit; }
    public void setAuxUnit(String auxUnit) { this.auxUnit = auxUnit; }
    public BigDecimal getAuxRate() { return auxRate; }
    public void setAuxRate(BigDecimal auxRate) { this.auxRate = auxRate; }
    public Integer getShelfLifeDays() { return shelfLifeDays; }
    public void setShelfLifeDays(Integer shelfLifeDays) { this.shelfLifeDays = shelfLifeDays; }
    public Integer getExpiryAlertDays() { return expiryAlertDays; }
    public void setExpiryAlertDays(Integer expiryAlertDays) { this.expiryAlertDays = expiryAlertDays; }
    public String getIsExpiryManage() { return isExpiryManage; }
    public void setIsExpiryManage(String isExpiryManage) { this.isExpiryManage = isExpiryManage; }
    public BigDecimal getSafetyStockMin() { return safetyStockMin; }
    public void setSafetyStockMin(BigDecimal safetyStockMin) { this.safetyStockMin = safetyStockMin; }
    public BigDecimal getSafetyStockMax() { return safetyStockMax; }
    public void setSafetyStockMax(BigDecimal safetyStockMax) { this.safetyStockMax = safetyStockMax; }
    public String getIsBatchManage() { return isBatchManage; }
    public void setIsBatchManage(String isBatchManage) { this.isBatchManage = isBatchManage; }
    public BigDecimal getCostPrice() { return costPrice; }
    public void setCostPrice(BigDecimal costPrice) { this.costPrice = costPrice; }
    public BigDecimal getSalePrice() { return salePrice; }
    public void setSalePrice(BigDecimal salePrice) { this.salePrice = salePrice; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public List<String> getMaterialTypes() { return materialTypes; }
    public void setMaterialTypes(List<String> materialTypes) { this.materialTypes = materialTypes; }
}
