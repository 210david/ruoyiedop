package com.ruoyi.mk.domain;

import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 售后管理对象 mk_aftersale
 *
 * @author ruoyi
 */
public class MkAftersale extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 售后ID */
    private Long aftersaleId;

    /** 售后编号 */
    @Excel(name = "售后编号")
    private String aftersaleNo;

    /** 客户名称 */
    @Excel(name = "客户名称")
    private String customerName;

    /** 关联销售订单编号 */
    @Excel(name = "关联订单")
    private String orderNo;

    /** 涉事物料名称 */
    @Excel(name = "物料名称")
    private String materialName;

    /** 物料编码 */
    @Excel(name = "物料编码")
    private String materialCode;

    /** 批次号 */
    @Excel(name = "批次号")
    private String batchNo;

    /** 售后日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "售后日期", width = 30, dateFormat = "yyyy-MM-dd")
    private Date aftersaleDate;

    /** 售后类型（quality/delivery/service） */
    @Excel(name = "售后类型", dictType = "marketing_aftersale_type")
    private String aftersaleType;

    /** 问题描述 */
    private String defectDesc;

    /** 严重程度（字典 marketing_aftersale_severity） */
    @Excel(name = "严重程度", dictType = "marketing_aftersale_severity")
    private String severity;

    /** 退货数量 */
    private java.math.BigDecimal returnQty;

    /** 退货金额 */
    private java.math.BigDecimal returnAmt;

    /** 索赔金额 */
    private java.math.BigDecimal claimAmt;

    /** 处理描述 */
    private String handleDesc;

    /** 处理结果（return/exchange/compensate/close） */
    @Excel(name = "处理结果", dictType = "marketing_aftersale_result")
    private String handleResult;

    /** 状态（字典 marketing_aftersale_status） */
    @Excel(name = "状态", dictType = "marketing_aftersale_status")
    private String aftersaleStatus;

    /** 关闭时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date closeTime;

    /** 删除标志 */
    private String delFlag;

    /** 归属部门(数据权限) */
    private Long deptId;

    public Long getAftersaleId() { return aftersaleId; }
    public void setAftersaleId(Long aftersaleId) { this.aftersaleId = aftersaleId; }
    public String getAftersaleNo() { return aftersaleNo; }
    public void setAftersaleNo(String aftersaleNo) { this.aftersaleNo = aftersaleNo; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public String getOrderNo() { return orderNo; }
    public void setOrderNo(String orderNo) { this.orderNo = orderNo; }
    public String getMaterialName() { return materialName; }
    public void setMaterialName(String materialName) { this.materialName = materialName; }
    public String getMaterialCode() { return materialCode; }
    public void setMaterialCode(String materialCode) { this.materialCode = materialCode; }
    public String getBatchNo() { return batchNo; }
    public void setBatchNo(String batchNo) { this.batchNo = batchNo; }
    public Date getAftersaleDate() { return aftersaleDate; }
    public void setAftersaleDate(Date aftersaleDate) { this.aftersaleDate = aftersaleDate; }
    public String getAftersaleType() { return aftersaleType; }
    public void setAftersaleType(String aftersaleType) { this.aftersaleType = aftersaleType; }
    public String getDefectDesc() { return defectDesc; }
    public void setDefectDesc(String defectDesc) { this.defectDesc = defectDesc; }
    public String getSeverity() { return severity; }
    public void setSeverity(String severity) { this.severity = severity; }
    public java.math.BigDecimal getReturnQty() { return returnQty; }
    public void setReturnQty(java.math.BigDecimal returnQty) { this.returnQty = returnQty; }
    public java.math.BigDecimal getReturnAmt() { return returnAmt; }
    public void setReturnAmt(java.math.BigDecimal returnAmt) { this.returnAmt = returnAmt; }
    public java.math.BigDecimal getClaimAmt() { return claimAmt; }
    public void setClaimAmt(java.math.BigDecimal claimAmt) { this.claimAmt = claimAmt; }
    public String getHandleDesc() { return handleDesc; }
    public void setHandleDesc(String handleDesc) { this.handleDesc = handleDesc; }
    public String getHandleResult() { return handleResult; }
    public void setHandleResult(String handleResult) { this.handleResult = handleResult; }
    public String getAftersaleStatus() { return aftersaleStatus; }
    public void setAftersaleStatus(String aftersaleStatus) { this.aftersaleStatus = aftersaleStatus; }
    public Date getCloseTime() { return closeTime; }
    public void setCloseTime(Date closeTime) { this.closeTime = closeTime; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
}
