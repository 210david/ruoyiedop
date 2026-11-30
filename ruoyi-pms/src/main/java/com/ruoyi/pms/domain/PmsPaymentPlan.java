package com.ruoyi.pms.domain;

import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 采购应付信息对象 pms_payment_plan
 *
 * @author ruoyi
 * @date 2026-11-29
 */
public class PmsPaymentPlan extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 应付ID */
    private Long planId;

    /** 合同ID */
    private Long contractId;

    /** 合同编号 */
    @Excel(name = "合同编号")
    private String contractNo;

    /** 采购订单ID */
    private Long orderId;

    /** 采购订单编号 */
    @Excel(name = "采购订单编号")
    private String orderNo;

    /** 供应商ID */
    private Long supplierId;

    /** 供应商名称 */
    @Excel(name = "供应商")
    private String supplierName;

    /** 期次 */
    private Integer periodNo;

    /** 应付金额 */
    @Excel(name = "应付金额")
    private BigDecimal planAmount;

    /** 退货冲减金额（有效退货单汇总，查询返回/同步写入） */
    @Excel(name = "退货冲减")
    private BigDecimal returnAmount;

    /** 应付日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "应付日期", width = 30, dateFormat = "yyyy-MM-dd")
    private Date planDate;

    /** 已付金额 */
    @Excel(name = "已付金额")
    private BigDecimal actualAmount;

    /** 最近付款日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "最近付款日期", width = 30, dateFormat = "yyyy-MM-dd")
    private Date actualDate;

    /** 商品明细 */
    @Excel(name = "商品明细")
    private String productDetail;

    /** 付款状态(0待付款 1已付款 2已逾期 3部分付款) */
    @Excel(name = "付款状态", readConverterExp = "0=待付款,1=已付款,2=已逾期,3=部分付款")
    private String paymentStatus;

    /** 付款方式 */
    private String paymentMethod;

    /** 银行账户 */
    private String bankAccount;

    /** 付款凭证附件 */
    private String payAttachment;

    /** 是否逾期(0否 1是) */
    private String overdueFlag;

    /** 来源类型(order=采购订单) */
    private String sourceType;

    /** 来源单据编号 */
    private String sourceNo;

    /** 未付金额（查询返回，不入库） */
    private BigDecimal unpaidAmount;

    /** 订单金额（关联 pms_purchase_order.total_amount，查询返回不入库） */
    private BigDecimal orderAmount;

    /** 净应付 = 订单金额 - 退货冲减（查询返回，不入库） */
    private BigDecimal netPayableAmount;

    /** 多付待退 = 已付 - 净应付（>0 表示退货后应付减少，供应商应退款，查询返回不入库） */
    private BigDecimal refundPendingAmount;

    /** 付款记录明细 */
    private List<PmsPaymentRecord> recordList;

    /** 是否存在待确认付款记录（查询返回，不入库） */
    private Boolean pendingFlag;

    /** 勾选导出的应付ID集合（逗号分隔，仅导出用） */
    private String planIds;

    /** 订单金额（订单选项查询返回，不入库） */
    private BigDecimal totalAmount;

    /** 订单日期（订单选项查询返回，不入库） */
    private Date orderDate;

    public Boolean getPendingFlag()
    {
        return pendingFlag;
    }

    public void setPendingFlag(Boolean pendingFlag)
    {
        this.pendingFlag = pendingFlag;
    }

    public String getPlanIds()
    {
        return planIds;
    }

    public void setPlanIds(String planIds)
    {
        this.planIds = planIds;
    }

    public BigDecimal getTotalAmount()
    {
        return totalAmount;
    }

    public void setTotalAmount(BigDecimal totalAmount)
    {
        this.totalAmount = totalAmount;
    }

    public Date getOrderDate()
    {
        return orderDate;
    }

    public void setOrderDate(Date orderDate)
    {
        this.orderDate = orderDate;
    }

    public Long getPlanId()
    {
        return planId;
    }

    public void setPlanId(Long planId)
    {
        this.planId = planId;
    }

    public Long getContractId()
    {
        return contractId;
    }

    public void setContractId(Long contractId)
    {
        this.contractId = contractId;
    }

    public String getContractNo()
    {
        return contractNo;
    }

    public void setContractNo(String contractNo)
    {
        this.contractNo = contractNo;
    }

    public Long getOrderId()
    {
        return orderId;
    }

    public void setOrderId(Long orderId)
    {
        this.orderId = orderId;
    }

    public String getOrderNo()
    {
        return orderNo;
    }

    public void setOrderNo(String orderNo)
    {
        this.orderNo = orderNo;
    }

    public Long getSupplierId()
    {
        return supplierId;
    }

    public void setSupplierId(Long supplierId)
    {
        this.supplierId = supplierId;
    }

    public String getSupplierName()
    {
        return supplierName;
    }

    public void setSupplierName(String supplierName)
    {
        this.supplierName = supplierName;
    }

    public Integer getPeriodNo()
    {
        return periodNo;
    }

    public void setPeriodNo(Integer periodNo)
    {
        this.periodNo = periodNo;
    }

    public BigDecimal getPlanAmount()
    {
        return planAmount;
    }

    public void setPlanAmount(BigDecimal planAmount)
    {
        this.planAmount = planAmount;
    }

    public BigDecimal getReturnAmount()
    {
        return returnAmount;
    }

    public void setReturnAmount(BigDecimal returnAmount)
    {
        this.returnAmount = returnAmount;
    }

    public Date getPlanDate()
    {
        return planDate;
    }

    public void setPlanDate(Date planDate)
    {
        this.planDate = planDate;
    }

    public BigDecimal getActualAmount()
    {
        return actualAmount;
    }

    public void setActualAmount(BigDecimal actualAmount)
    {
        this.actualAmount = actualAmount;
    }

    public Date getActualDate()
    {
        return actualDate;
    }

    public void setActualDate(Date actualDate)
    {
        this.actualDate = actualDate;
    }

    public String getProductDetail()
    {
        return productDetail;
    }

    public void setProductDetail(String productDetail)
    {
        this.productDetail = productDetail;
    }

    public String getPaymentStatus()
    {
        return paymentStatus;
    }

    public void setPaymentStatus(String paymentStatus)
    {
        this.paymentStatus = paymentStatus;
    }

    public String getPaymentMethod()
    {
        return paymentMethod;
    }

    public void setPaymentMethod(String paymentMethod)
    {
        this.paymentMethod = paymentMethod;
    }

    public String getBankAccount()
    {
        return bankAccount;
    }

    public void setBankAccount(String bankAccount)
    {
        this.bankAccount = bankAccount;
    }

    public String getPayAttachment()
    {
        return payAttachment;
    }

    public void setPayAttachment(String payAttachment)
    {
        this.payAttachment = payAttachment;
    }

    public String getOverdueFlag()
    {
        return overdueFlag;
    }

    public void setOverdueFlag(String overdueFlag)
    {
        this.overdueFlag = overdueFlag;
    }

    public String getSourceType()
    {
        return sourceType;
    }

    public void setSourceType(String sourceType)
    {
        this.sourceType = sourceType;
    }

    public String getSourceNo()
    {
        return sourceNo;
    }

    public void setSourceNo(String sourceNo)
    {
        this.sourceNo = sourceNo;
    }

    public BigDecimal getUnpaidAmount()
    {
        if (planAmount != null)
        {
            BigDecimal paid = actualAmount != null ? actualAmount : BigDecimal.ZERO;
            BigDecimal ret = returnAmount != null ? returnAmount : BigDecimal.ZERO;
            return planAmount.subtract(ret).subtract(paid).max(BigDecimal.ZERO);
        }
        return unpaidAmount;
    }

    public void setUnpaidAmount(BigDecimal unpaidAmount)
    {
        this.unpaidAmount = unpaidAmount;
    }

    public BigDecimal getOrderAmount()
    {
        return orderAmount;
    }

    public void setOrderAmount(BigDecimal orderAmount)
    {
        this.orderAmount = orderAmount;
    }

    public BigDecimal getNetPayableAmount()
    {
        return netPayableAmount;
    }

    public void setNetPayableAmount(BigDecimal netPayableAmount)
    {
        this.netPayableAmount = netPayableAmount;
    }

    public BigDecimal getRefundPendingAmount()
    {
        return refundPendingAmount;
    }

    public void setRefundPendingAmount(BigDecimal refundPendingAmount)
    {
        this.refundPendingAmount = refundPendingAmount;
    }

    public List<PmsPaymentRecord> getRecordList()
    {
        return recordList;
    }

    public void setRecordList(List<PmsPaymentRecord> recordList)
    {
        this.recordList = recordList;
    }
}
