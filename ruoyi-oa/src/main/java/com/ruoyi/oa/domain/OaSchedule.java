package com.ruoyi.oa.domain;

import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 日程安排对象 biz_oa_schedule
 *
 * @author ruoyi
 */
public class OaSchedule extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 日程ID */
    private Long scheduleId;

    /** 日程标题 */
    @Excel(name = "日程标题")
    @NotBlank(message = "日程标题不能为空")
    private String title;

    /** 日程类型 */
    @Excel(name = "日程类型", dictType = "oa_schedule_type")
    private String scheduleType;

    /** 开始时间 */
    @Excel(name = "开始时间", width = 150, dateFormat = "yyyy-MM-dd HH:mm")
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm", timezone = "GMT+8")
    @NotNull(message = "开始时间不能为空")
    private Date startTime;

    /** 结束时间 */
    @Excel(name = "结束时间", width = 150, dateFormat = "yyyy-MM-dd HH:mm")
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm", timezone = "GMT+8")
    private Date endTime;

    /** 是否全天 */
    @Excel(name = "是否全天", readConverterExp = "0=否,1=是")
    private String allDay;

    /** 地点 */
    @Excel(name = "地点")
    private String location;

    /** 参与人 */
    @Excel(name = "参与人")
    private String participants;

    /** 参与人ID串(逗号分隔,关联sys_user.user_id) */
    private String participantIds;

    /** 日程内容 */
    private String content;

    /** 提醒 */
    private String reminder;

    /** 日历颜色 */
    private String color;

    /** 所属人 */
    @Excel(name = "所属人")
    private String owner;

    /** 状态 */
    @Excel(name = "状态", dictType = "oa_schedule_status")
    private String status;

    /** 删除标志 */
    private String delFlag;

    public Long getScheduleId() { return scheduleId; }
    public void setScheduleId(Long scheduleId) { this.scheduleId = scheduleId; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }
    public String getScheduleType() { return scheduleType; }
    public void setScheduleType(String scheduleType) { this.scheduleType = scheduleType; }
    public Date getStartTime() { return startTime; }
    public void setStartTime(Date startTime) { this.startTime = startTime; }
    public Date getEndTime() { return endTime; }
    public void setEndTime(Date endTime) { this.endTime = endTime; }
    public String getAllDay() { return allDay; }
    public void setAllDay(String allDay) { this.allDay = allDay; }
    public String getLocation() { return location; }
    public void setLocation(String location) { this.location = location; }
    public String getParticipants() { return participants; }
    public void setParticipants(String participants) { this.participants = participants; }
    public String getParticipantIds() { return participantIds; }
    public void setParticipantIds(String participantIds) { this.participantIds = participantIds; }
    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }
    public String getReminder() { return reminder; }
    public void setReminder(String reminder) { this.reminder = reminder; }
    public String getColor() { return color; }
    public void setColor(String color) { this.color = color; }
    public String getOwner() { return owner; }
    public void setOwner(String owner) { this.owner = owner; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
