package com.ruoyi.aps.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 待排产需求对象 aps_demand
 *
 * 销售订单自动同步 + 手工新增，转计划后关闭。
 *
 * @author ruoyi
 */
public class ApsDemand extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 需求ID */
    private Long demandId;

    /** 需求单号（aps_demand 规则自动生成） */
    @Excel(name = "需求单号")
    private String demandNo;

    /** 销售订单ID（mk_order） */
    private Long orderId;

    /** 销售订单号 */
    @Excel(name = "订单号")
    private String orderNo;

    /** 订单明细ID（mk_order_item） */
    private Long orderItemId;

    /** 订单行号 */
    @Excel(name = "行号")
    private Integer lineNo;

    /** 客户名称（冗余） */
    @Excel(name = "客户名称")
    private String customerName;

    /** 产品ID */
    private Long productId;

    /** 产品编码 */
    @Excel(name = "产品编码")
    private String productCode;

    /** 产品名称 */
    @Excel(name = "产品名称")
    private String productName;

    /** 规格型号 */
    private String specModel;

    /** 计量单位 */
    private String unit;

    /** 订单数量 */
    @Excel(name = "订单数量")
    private BigDecimal demandQty;

    /** 已转计划数量 */
    @Excel(name = "已转计划数量")
    private BigDecimal planedQty;

    /** 交货日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "交货日期", width = 20, dateFormat = "yyyy-MM-dd")
    private Date demandDate;

    /** 是否出口订单（0=否,1=是） */
    @Excel(name = "出口订单", readConverterExp = "0=否,1=是")
    private String isExport;

    /** 需求状态（字典 aps_demand_status） */
    @Excel(name = "需求状态", dictType = "aps_demand_status")
    private String demandStatus;

    /** 部门ID（数据权限） */
    private Long deptId;

    /** 删除标志 */
    private String delFlag;

    public Long getDemandId() { return demandId; }
    public void setDemandId(Long demandId) { this.demandId = demandId; }
    public String getDemandNo() { return demandNo; }
    public void setDemandNo(String demandNo) { this.demandNo = demandNo; }
    public Long getOrderId() { return orderId; }
    public void setOrderId(Long orderId) { this.orderId = orderId; }
    public String getOrderNo() { return orderNo; }
    public void setOrderNo(String orderNo) { this.orderNo = orderNo; }
    public Long getOrderItemId() { return orderItemId; }
    public void setOrderItemId(Long orderItemId) { this.orderItemId = orderItemId; }
    public Integer getLineNo() { return lineNo; }
    public void setLineNo(Integer lineNo) { this.lineNo = lineNo; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public Long getProductId() { return productId; }
    public void setProductId(Long productId) { this.productId = productId; }
    public String getProductCode() { return productCode; }
    public void setProductCode(String productCode) { this.productCode = productCode; }
    public String getProductName() { return productName; }
    public void setProductName(String productName) { this.productName = productName; }
    public String getSpecModel() { return specModel; }
    public void setSpecModel(String specModel) { this.specModel = specModel; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public BigDecimal getDemandQty() { return demandQty; }
    public void setDemandQty(BigDecimal demandQty) { this.demandQty = demandQty; }
    public BigDecimal getPlanedQty() { return planedQty; }
    public void setPlanedQty(BigDecimal planedQty) { this.planedQty = planedQty; }
    public Date getDemandDate() { return demandDate; }
    public void setDemandDate(Date demandDate) { this.demandDate = demandDate; }
    public String getIsExport() { return isExport; }
    public void setIsExport(String isExport) { this.isExport = isExport; }
    public String getDemandStatus() { return demandStatus; }
    public void setDemandStatus(String demandStatus) { this.demandStatus = demandStatus; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
