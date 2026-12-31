package com.ruoyi.aps.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 工单进度回传对象 aps_wo_progress
 *
 * 生产执行侧经开放接口上报，驱动进度看板与工单累计完成量。
 *
 * @author ruoyi
 */
public class ApsWoProgress extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 进度ID */
    private Long progressId;

    /** 工单ID */
    private Long woId;

    /** 工单号（冗余） */
    private String woNo;

    /** 工序名称 */
    private String processName;

    /** 本次报工合格数量 */
    private BigDecimal reportQty;

    /** 本次不合格数量 */
    private BigDecimal defectQty;

    /** 报工人 */
    private String reportBy;

    /** 报工时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date reportTime;

    /** 数据来源（openapi=开放接口,manual=手工） */
    private String source;

    public Long getProgressId() { return progressId; }
    public void setProgressId(Long progressId) { this.progressId = progressId; }
    public Long getWoId() { return woId; }
    public void setWoId(Long woId) { this.woId = woId; }
    public String getWoNo() { return woNo; }
    public void setWoNo(String woNo) { this.woNo = woNo; }
    public String getProcessName() { return processName; }
    public void setProcessName(String processName) { this.processName = processName; }
    public BigDecimal getReportQty() { return reportQty; }
    public void setReportQty(BigDecimal reportQty) { this.reportQty = reportQty; }
    public BigDecimal getDefectQty() { return defectQty; }
    public void setDefectQty(BigDecimal defectQty) { this.defectQty = defectQty; }
    public String getReportBy() { return reportBy; }
    public void setReportBy(String reportBy) { this.reportBy = reportBy; }
    public Date getReportTime() { return reportTime; }
    public void setReportTime(Date reportTime) { this.reportTime = reportTime; }
    public String getSource() { return source; }
    public void setSource(String source) { this.source = source; }
}
