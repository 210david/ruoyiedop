package com.ruoyi.wms.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 物流运单表 wms_logistics_waybill
 *
 * @author ruoyi
 */
public class WmsLogisticsWaybill extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 运单ID */
    private Long waybillId;

    /** 运单号 */
    @Excel(name = "运单号")
    private String waybillNo;

    /** 关联出库单ID */
    private Long outboundId;

    /** 关联出库单号 */
    @Excel(name = "关联出库单号")
    private String outboundNo;

    /** 物流公司（承运商） */
    @Excel(name = "物流公司")
    private String carrierName;

    /** 承运商物流单号 */
    @Excel(name = "物流单号")
    private String trackingNo;

    /** 车牌号 */
    @Excel(name = "车牌号")
    private String vehicleNo;

    /** 司机姓名 */
    @Excel(name = "司机姓名")
    private String driverName;

    /** 司机联系电话 */
    @Excel(name = "司机联系电话")
    private String driverPhone;

    /** 发货地 */
    @Excel(name = "发货地")
    private String origin;

    /** 收货地址 */
    @Excel(name = "收货地址")
    private String destination;

    /** 收货人 */
    @Excel(name = "收货人")
    private String receiverName;

    /** 收货人电话 */
    @Excel(name = "收货人电话")
    private String receiverPhone;

    /** 货物件数 */
    @Excel(name = "货物件数")
    private BigDecimal totalQty;

    /** 重量(kg) */
    @Excel(name = "重量(kg)")
    private BigDecimal weight;

    /** 运费(元) */
    @Excel(name = "运费(元)")
    private BigDecimal freightAmount;

    /** 发货日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "发货日期", dateFormat = "yyyy-MM-dd")
    private Date shipDate;

    /** 签收时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date signDate;

    /** 状态 */
    @Excel(name = "状态", readConverterExp = "0=待发货,1=运输中,2=已签收,3=已作废")
    private String status;

    /** 删除标志 */
    private String delFlag;

    public Long getWaybillId() { return waybillId; }
    public void setWaybillId(Long waybillId) { this.waybillId = waybillId; }
    public String getWaybillNo() { return waybillNo; }
    public void setWaybillNo(String waybillNo) { this.waybillNo = waybillNo; }
    public Long getOutboundId() { return outboundId; }
    public void setOutboundId(Long outboundId) { this.outboundId = outboundId; }
    public String getOutboundNo() { return outboundNo; }
    public void setOutboundNo(String outboundNo) { this.outboundNo = outboundNo; }
    public String getCarrierName() { return carrierName; }
    public void setCarrierName(String carrierName) { this.carrierName = carrierName; }
    public String getTrackingNo() { return trackingNo; }
    public void setTrackingNo(String trackingNo) { this.trackingNo = trackingNo; }
    public String getVehicleNo() { return vehicleNo; }
    public void setVehicleNo(String vehicleNo) { this.vehicleNo = vehicleNo; }
    public String getDriverName() { return driverName; }
    public void setDriverName(String driverName) { this.driverName = driverName; }
    public String getDriverPhone() { return driverPhone; }
    public void setDriverPhone(String driverPhone) { this.driverPhone = driverPhone; }
    public String getOrigin() { return origin; }
    public void setOrigin(String origin) { this.origin = origin; }
    public String getDestination() { return destination; }
    public void setDestination(String destination) { this.destination = destination; }
    public String getReceiverName() { return receiverName; }
    public void setReceiverName(String receiverName) { this.receiverName = receiverName; }
    public String getReceiverPhone() { return receiverPhone; }
    public void setReceiverPhone(String receiverPhone) { this.receiverPhone = receiverPhone; }
    public BigDecimal getTotalQty() { return totalQty; }
    public void setTotalQty(BigDecimal totalQty) { this.totalQty = totalQty; }
    public BigDecimal getWeight() { return weight; }
    public void setWeight(BigDecimal weight) { this.weight = weight; }
    public BigDecimal getFreightAmount() { return freightAmount; }
    public void setFreightAmount(BigDecimal freightAmount) { this.freightAmount = freightAmount; }
    public Date getShipDate() { return shipDate; }
    public void setShipDate(Date shipDate) { this.shipDate = shipDate; }
    public Date getSignDate() { return signDate; }
    public void setSignDate(Date signDate) { this.signDate = signDate; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
