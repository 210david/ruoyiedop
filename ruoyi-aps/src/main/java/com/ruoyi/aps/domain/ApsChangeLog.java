package com.ruoyi.aps.domain;

import java.util.Date;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 计划变更记录对象 aps_change_log
 *
 * 计划/工单变更留痕；变更同时经消息中心向生产、仓储、采购岗位推送待办。
 *
 * @author ruoyi
 */
public class ApsChangeLog extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 变更ID */
    private Long changeId;

    /** 业务类型（字典 aps_change_biz：1=生产计划,2=生产工单） */
    private String bizType;

    /** 业务ID */
    private Long bizId;

    /** 业务编号（计划号/工单号） */
    private String bizNo;

    /** 变更类型（字典 aps_change_type） */
    private String changeType;

    /** 变更前内容 */
    private String changeBefore;

    /** 变更后内容 */
    private String changeAfter;

    /** 变更原因 */
    private String changeReason;

    /** 变更时间 */
    private Date createTime;

    public Long getChangeId() { return changeId; }
    public void setChangeId(Long changeId) { this.changeId = changeId; }
    public String getBizType() { return bizType; }
    public void setBizType(String bizType) { this.bizType = bizType; }
    public Long getBizId() { return bizId; }
    public void setBizId(Long bizId) { this.bizId = bizId; }
    public String getBizNo() { return bizNo; }
    public void setBizNo(String bizNo) { this.bizNo = bizNo; }
    public String getChangeType() { return changeType; }
    public void setChangeType(String changeType) { this.changeType = changeType; }
    public String getChangeBefore() { return changeBefore; }
    public void setChangeBefore(String changeBefore) { this.changeBefore = changeBefore; }
    public String getChangeAfter() { return changeAfter; }
    public void setChangeAfter(String changeAfter) { this.changeAfter = changeAfter; }
    public String getChangeReason() { return changeReason; }
    public void setChangeReason(String changeReason) { this.changeReason = changeReason; }
    public Date getCreateTime() { return createTime; }
    public void setCreateTime(Date createTime) { this.createTime = createTime; }
}
