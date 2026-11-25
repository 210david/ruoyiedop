package com.ruoyi.oa.domain;

import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotBlank;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 会议管理对象 biz_oa_meeting
 */
public class OaMeeting extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long meetingId;

    @NotBlank(message = "会议主题不能为空")
    @Excel(name = "会议主题")
    private String title;

    @Excel(name = "会议类型", dictType = "oa_meeting_type")
    private String meetingType;

    @Excel(name = "会议室")
    private String meetingRoom;

    @Excel(name = "主持人")
    private String hostName;

    @Excel(name = "记录人")
    private String recorder;

    @Excel(name = "参会人员")
    private String attendees;

    @Excel(name = "参会人数")
    private Integer attendeeCount;

    @JsonFormat(pattern = "yyyy-MM-dd HH:mm")
    @Excel(name = "开始时间", width = 150, dateFormat = "yyyy-MM-dd HH:mm")
    private Date startTime;

    @JsonFormat(pattern = "yyyy-MM-dd HH:mm")
    @Excel(name = "结束时间", width = 150, dateFormat = "yyyy-MM-dd HH:mm")
    private Date endTime;

    /** 会议议程（长文本，不参与导入导出） */
    private String agenda;

    /** 会议纪要（长文本，不参与导入导出） */
    private String summary;

    @Excel(name = "状态", dictType = "oa_meeting_status")
    private String status;

    private String attachment;

    private String delFlag;

    public Long getMeetingId() { return meetingId; }
    public void setMeetingId(Long meetingId) { this.meetingId = meetingId; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }
    public String getMeetingType() { return meetingType; }
    public void setMeetingType(String meetingType) { this.meetingType = meetingType; }
    public String getMeetingRoom() { return meetingRoom; }
    public void setMeetingRoom(String meetingRoom) { this.meetingRoom = meetingRoom; }
    public String getHostName() { return hostName; }
    public void setHostName(String hostName) { this.hostName = hostName; }
    public String getRecorder() { return recorder; }
    public void setRecorder(String recorder) { this.recorder = recorder; }
    public String getAttendees() { return attendees; }
    public void setAttendees(String attendees) { this.attendees = attendees; }
    public Integer getAttendeeCount() { return attendeeCount; }
    public void setAttendeeCount(Integer attendeeCount) { this.attendeeCount = attendeeCount; }
    public Date getStartTime() { return startTime; }
    public void setStartTime(Date startTime) { this.startTime = startTime; }
    public Date getEndTime() { return endTime; }
    public void setEndTime(Date endTime) { this.endTime = endTime; }
    public String getAgenda() { return agenda; }
    public void setAgenda(String agenda) { this.agenda = agenda; }
    public String getSummary() { return summary; }
    public void setSummary(String summary) { this.summary = summary; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getAttachment() { return attachment; }
    public void setAttachment(String attachment) { this.attachment = attachment; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
