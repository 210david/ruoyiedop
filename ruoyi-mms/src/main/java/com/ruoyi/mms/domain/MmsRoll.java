package com.ruoyi.mms.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 卷级明细表 mms_roll（称重打标-一卷一码核心表）
 *
 * 状态机：0待称重 1已称重 2已判定 3已打印 4已入库 5已付货 6已结算 9作废
 * 判定结果：0待判 1合格 2超内控在国标内(待复检/让步) 3不合格(禁打)
 *
 * @author ruoyi
 */
public class MmsRoll extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 卷id */
    private Long id;

    /** 卷码(唯一) */
    @Excel(name = "卷码")
    private String rollCode;

    /** 完工入库单id */
    private Long finishId;

    /** 工单id */
    private Long workOrderId;

    /** 工单号（联查展示用） */
    @Excel(name = "工单编号")
    private String workOrderNo;

    /** Agent提交序号(幂等键组成部分) */
    private String agentSeq;

    /** 批次号 */
    private String batchNo;

    /** 称重工位id */
    private Long deviceId;

    /** 工位编码（联查展示用） */
    private String deviceCode;

    /** 机台号 */
    @Excel(name = "机台")
    private String machineNo;

    /** 班次 */
    @Excel(name = "班次")
    private String shiftNo;

    /** 操作工 */
    @Excel(name = "操作工")
    private String operator;

    /** 宽度mm */
    private BigDecimal widthMm;

    /** 厚度mm */
    private BigDecimal thicknessMm;

    /** 参考长度m */
    private BigDecimal nominalLength;

    /** 毛重kg(秤值) */
    @Excel(name = "毛重kg")
    private BigDecimal grossWeight;

    /** 皮重kg */
    @Excel(name = "皮重kg")
    private BigDecimal tareWeight;

    /** 净重kg(后端计算) */
    @Excel(name = "净重kg")
    private BigDecimal netWeight;

    /** 重量来源 1自动秤 2手工补录(需特批) */
    private String weightSource;

    /** 秤编号 */
    private String scaleNo;

    /** 称重时间 */
    @Excel(name = "称重时间", width = 30, dateFormat = "yyyy-MM-dd HH:mm:ss")
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date weighedTime;

    /** 检验标准id(qms_inspect_std.std_id) */
    private Long standardId;

    /** 判定时标准快照：标称/内控上下限/国标上下限/皮重，历史判定以快照为准 */
    private String stdSnapshot;

    /** 判定结果 0待判 1合格 2超内控在国标内 3不合格 */
    @Excel(name = "判定结果", readConverterExp = "0=待判,1=合格,2=超内控在国标内,3=不合格")
    private String judgeResult;

    /** 判定偏差(净重-标称kg) */
    @Excel(name = "判定偏差kg")
    private BigDecimal judgeDeviation;

    /** 判定时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date judgeTime;

    /** 处置类型 2让步接收 3返工 4报废 5复检通过 */
    @Excel(name = "处置", readConverterExp = "2=让步接收,3=返工,4=报废,5=复检通过")
    private String disposeType;

    /** 处置人 */
    private String disposeBy;

    /** 处置时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date disposeTime;

    /** 打印授权号(一次性) */
    private String printAuthNo;

    /** 授权号有效期 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date authExpireAt;

    /** 打印状态 0未授权 1已授权 2已打印 3补打 4作废 */
    @Excel(name = "打印状态", readConverterExp = "0=未授权,1=已授权,2=已打印,3=补打,4=已作废")
    private String printStatus;

    /** 打印次数 */
    private Integer printCount;

    /** 打印时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date printTime;

    /** 标签模板id */
    private Long labelTemplateId;

    /** 状态 0待称重 1已称重 2已判定 3已打印 4已入库 5已付货 6已结算 9作废 */
    @Excel(name = "状态", readConverterExp = "0=待称重,1=已称重,2=已判定,3=已打印,4=已入库,5=已付货,6=已结算,9=作废")
    private String status;

    /** 入库时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date inboundTime;

    /** 付货时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date outboundTime;

    /** 删除标志 */
    private String delFlag;

    /** TSPL/ZPL 模板正文（打印授权响应携带，不落库） */
    private String labelContent;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getRollCode() { return rollCode; }
    public void setRollCode(String rollCode) { this.rollCode = rollCode; }
    public Long getFinishId() { return finishId; }
    public void setFinishId(Long finishId) { this.finishId = finishId; }
    public Long getWorkOrderId() { return workOrderId; }
    public void setWorkOrderId(Long workOrderId) { this.workOrderId = workOrderId; }
    public String getWorkOrderNo() { return workOrderNo; }
    public void setWorkOrderNo(String workOrderNo) { this.workOrderNo = workOrderNo; }
    public String getAgentSeq() { return agentSeq; }
    public void setAgentSeq(String agentSeq) { this.agentSeq = agentSeq; }
    public String getBatchNo() { return batchNo; }
    public void setBatchNo(String batchNo) { this.batchNo = batchNo; }
    public Long getDeviceId() { return deviceId; }
    public void setDeviceId(Long deviceId) { this.deviceId = deviceId; }
    public String getDeviceCode() { return deviceCode; }
    public void setDeviceCode(String deviceCode) { this.deviceCode = deviceCode; }
    public String getMachineNo() { return machineNo; }
    public void setMachineNo(String machineNo) { this.machineNo = machineNo; }
    public String getShiftNo() { return shiftNo; }
    public void setShiftNo(String shiftNo) { this.shiftNo = shiftNo; }
    public String getOperator() { return operator; }
    public void setOperator(String operator) { this.operator = operator; }
    public BigDecimal getWidthMm() { return widthMm; }
    public void setWidthMm(BigDecimal widthMm) { this.widthMm = widthMm; }
    public BigDecimal getThicknessMm() { return thicknessMm; }
    public void setThicknessMm(BigDecimal thicknessMm) { this.thicknessMm = thicknessMm; }
    public BigDecimal getNominalLength() { return nominalLength; }
    public void setNominalLength(BigDecimal nominalLength) { this.nominalLength = nominalLength; }
    public BigDecimal getGrossWeight() { return grossWeight; }
    public void setGrossWeight(BigDecimal grossWeight) { this.grossWeight = grossWeight; }
    public BigDecimal getTareWeight() { return tareWeight; }
    public void setTareWeight(BigDecimal tareWeight) { this.tareWeight = tareWeight; }
    public BigDecimal getNetWeight() { return netWeight; }
    public void setNetWeight(BigDecimal netWeight) { this.netWeight = netWeight; }
    public String getWeightSource() { return weightSource; }
    public void setWeightSource(String weightSource) { this.weightSource = weightSource; }
    public String getScaleNo() { return scaleNo; }
    public void setScaleNo(String scaleNo) { this.scaleNo = scaleNo; }
    public Date getWeighedTime() { return weighedTime; }
    public void setWeighedTime(Date weighedTime) { this.weighedTime = weighedTime; }
    public Long getStandardId() { return standardId; }
    public void setStandardId(Long standardId) { this.standardId = standardId; }
    public String getStdSnapshot() { return stdSnapshot; }
    public void setStdSnapshot(String stdSnapshot) { this.stdSnapshot = stdSnapshot; }
    public String getJudgeResult() { return judgeResult; }
    public void setJudgeResult(String judgeResult) { this.judgeResult = judgeResult; }
    public BigDecimal getJudgeDeviation() { return judgeDeviation; }
    public void setJudgeDeviation(BigDecimal judgeDeviation) { this.judgeDeviation = judgeDeviation; }
    public Date getJudgeTime() { return judgeTime; }
    public void setJudgeTime(Date judgeTime) { this.judgeTime = judgeTime; }
    public String getDisposeType() { return disposeType; }
    public void setDisposeType(String disposeType) { this.disposeType = disposeType; }
    public String getDisposeBy() { return disposeBy; }
    public void setDisposeBy(String disposeBy) { this.disposeBy = disposeBy; }
    public Date getDisposeTime() { return disposeTime; }
    public void setDisposeTime(Date disposeTime) { this.disposeTime = disposeTime; }
    public String getPrintAuthNo() { return printAuthNo; }
    public void setPrintAuthNo(String printAuthNo) { this.printAuthNo = printAuthNo; }
    public Date getAuthExpireAt() { return authExpireAt; }
    public void setAuthExpireAt(Date authExpireAt) { this.authExpireAt = authExpireAt; }
    public String getPrintStatus() { return printStatus; }
    public void setPrintStatus(String printStatus) { this.printStatus = printStatus; }
    public Integer getPrintCount() { return printCount; }
    public void setPrintCount(Integer printCount) { this.printCount = printCount; }
    public Date getPrintTime() { return printTime; }
    public void setPrintTime(Date printTime) { this.printTime = printTime; }
    public Long getLabelTemplateId() { return labelTemplateId; }
    public void setLabelTemplateId(Long labelTemplateId) { this.labelTemplateId = labelTemplateId; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public Date getInboundTime() { return inboundTime; }
    public void setInboundTime(Date inboundTime) { this.inboundTime = inboundTime; }
    public Date getOutboundTime() { return outboundTime; }
    public void setOutboundTime(Date outboundTime) { this.outboundTime = outboundTime; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public String getLabelContent() { return labelContent; }
    public void setLabelContent(String labelContent) { this.labelContent = labelContent; }
}
