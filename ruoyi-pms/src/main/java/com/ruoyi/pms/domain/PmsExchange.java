package com.ruoyi.pms.domain;

import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 采购换货对象 pms_exchange
 *
 * 与销售换货（mk_exchange）同构：针对采购订单的收货后换货处理
 * @author ruoyi
 */
public class PmsExchange extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 换货ID */
    private Long exchangeId;

    /** 换货编号 */
    @Excel(name = "换货编号")
    private String exchangeNo;

    /** 采购订单ID */
    private Long orderId;

    /** 采购订单编号 */
    @Excel(name = "采购订单编号")
    private String orderNo;

    /** 供应商ID */
    private Long supplierId;

    /** 供应商名称 */
    @Excel(name = "供应商名称")
    private String supplierName;

    /** 换货总数量 */
    @Excel(name = "换货总数量")
    private BigDecimal totalQty;

    /** 换货原因 */
    @Excel(name = "换货原因")
    private String exchangeReason;

    /** 换货状态（0待审批 1已批准 2已驳回 3已完成） */
    @Excel(name = "换货状态", dictType = "pms_exchange_status")
    private String exchangeStatus;

    /** 审批意见 */
    private String approveOpinion;

    /** 审批人 */
    private String approveBy;

    /** 审批时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date approveTime;

    /** 换货完成日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "完成日期", width = 30, dateFormat = "yyyy-MM-dd")
    private Date finishDate;

    /** 删除标志 */
    private String delFlag;

    /** 换货明细列表 */
    private List<PmsExchangeItem> detailList;

    public Long getExchangeId() { return exchangeId; }
    public void setExchangeId(Long exchangeId) { this.exchangeId = exchangeId; }
    public String getExchangeNo() { return exchangeNo; }
    public void setExchangeNo(String exchangeNo) { this.exchangeNo = exchangeNo; }
    public Long getOrderId() { return orderId; }
    public void setOrderId(Long orderId) { this.orderId = orderId; }
    public String getOrderNo() { return orderNo; }
    public void setOrderNo(String orderNo) { this.orderNo = orderNo; }
    public Long getSupplierId() { return supplierId; }
    public void setSupplierId(Long supplierId) { this.supplierId = supplierId; }
    public String getSupplierName() { return supplierName; }
    public void setSupplierName(String supplierName) { this.supplierName = supplierName; }
    public BigDecimal getTotalQty() { return totalQty; }
    public void setTotalQty(BigDecimal totalQty) { this.totalQty = totalQty; }
    public String getExchangeReason() { return exchangeReason; }
    public void setExchangeReason(String exchangeReason) { this.exchangeReason = exchangeReason; }
    public String getExchangeStatus() { return exchangeStatus; }
    public void setExchangeStatus(String exchangeStatus) { this.exchangeStatus = exchangeStatus; }
    public String getApproveOpinion() { return approveOpinion; }
    public void setApproveOpinion(String approveOpinion) { this.approveOpinion = approveOpinion; }
    public String getApproveBy() { return approveBy; }
    public void setApproveBy(String approveBy) { this.approveBy = approveBy; }
    public Date getApproveTime() { return approveTime; }
    public void setApproveTime(Date approveTime) { this.approveTime = approveTime; }
    public Date getFinishDate() { return finishDate; }
    public void setFinishDate(Date finishDate) { this.finishDate = finishDate; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public List<PmsExchangeItem> getDetailList() { return detailList; }
    public void setDetailList(List<PmsExchangeItem> detailList) { this.detailList = detailList; }
}
