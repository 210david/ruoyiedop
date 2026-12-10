package com.ruoyi.mms.domain;

import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 称重工位设备表 mms_device
 *
 * @author ruoyi
 */
public class MmsDevice extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 工位id */
    private Long id;

    /** 工位编码 */
    @Excel(name = "工位编码")
    private String deviceCode;

    /** 工位名称 */
    @Excel(name = "工位名称")
    private String deviceName;

    /** 所属部门/车间 */
    private Long deptId;

    /** 秤串口/COM */
    @Excel(name = "秤串口")
    private String scalePort;

    /** 波特率 */
    private Integer scaleBaud;

    /** 秤协议 SICS/CONTINUOUS */
    @Excel(name = "秤协议")
    private String scaleProtocol;

    /** 打印机IP */
    @Excel(name = "打印机IP")
    private String printerIp;

    /** 打印机端口 */
    @Excel(name = "打印机端口")
    private Integer printerPort;

    /** 打印语言 ZPL2/TSPL */
    @Excel(name = "打印语言")
    private String printerLang;

    /** 绑定产能单元/机台(mms_resource) */
    private Long resourceId;

    /** 机台名称（联查展示用） */
    @Excel(name = "绑定机台")
    private String resourceName;

    /** 默认标签模板id */
    private Long labelTemplateId;

    /** 在线状态 0离线 1在线 */
    @Excel(name = "在线状态", readConverterExp = "0=离线,1=在线")
    private String onlineStatus;

    /** 最后心跳时间 */
    @Excel(name = "最后心跳", width = 30, dateFormat = "yyyy-MM-dd HH:mm:ss")
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date lastHeartbeat;

    /** 删除标志 */
    private String delFlag;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getDeviceCode() { return deviceCode; }
    public void setDeviceCode(String deviceCode) { this.deviceCode = deviceCode; }
    public String getDeviceName() { return deviceName; }
    public void setDeviceName(String deviceName) { this.deviceName = deviceName; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public String getScalePort() { return scalePort; }
    public void setScalePort(String scalePort) { this.scalePort = scalePort; }
    public Integer getScaleBaud() { return scaleBaud; }
    public void setScaleBaud(Integer scaleBaud) { this.scaleBaud = scaleBaud; }
    public String getScaleProtocol() { return scaleProtocol; }
    public void setScaleProtocol(String scaleProtocol) { this.scaleProtocol = scaleProtocol; }
    public String getPrinterIp() { return printerIp; }
    public void setPrinterIp(String printerIp) { this.printerIp = printerIp; }
    public Integer getPrinterPort() { return printerPort; }
    public void setPrinterPort(Integer printerPort) { this.printerPort = printerPort; }
    public String getPrinterLang() { return printerLang; }
    public void setPrinterLang(String printerLang) { this.printerLang = printerLang; }
    public Long getResourceId() { return resourceId; }
    public void setResourceId(Long resourceId) { this.resourceId = resourceId; }
    public String getResourceName() { return resourceName; }
    public void setResourceName(String resourceName) { this.resourceName = resourceName; }
    public Long getLabelTemplateId() { return labelTemplateId; }
    public void setLabelTemplateId(Long labelTemplateId) { this.labelTemplateId = labelTemplateId; }
    public String getOnlineStatus() { return onlineStatus; }
    public void setOnlineStatus(String onlineStatus) { this.onlineStatus = onlineStatus; }
    public Date getLastHeartbeat() { return lastHeartbeat; }
    public void setLastHeartbeat(Date lastHeartbeat) { this.lastHeartbeat = lastHeartbeat; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
