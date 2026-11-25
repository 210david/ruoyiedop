package com.ruoyi.oa.domain;

import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotBlank;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 通知公告对象 biz_oa_notice
 */
public class OaNotice extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long noticeId;

    @NotBlank(message = "公告标题不能为空")
    @Excel(name = "公告标题")
    private String title;

    @Excel(name = "公告类型", dictType = "oa_notice_type")
    private String noticeType;

    @Excel(name = "重要级别", dictType = "oa_notice_priority")
    private String priority;

    /** 公告内容（富文本，不参与导入导出） */
    private String content;

    @Excel(name = "发布部门")
    private String publishDept;

    @Excel(name = "发布人")
    private String publisher;

    @JsonFormat(pattern = "yyyy-MM-dd HH:mm")
    @Excel(name = "发布时间", width = 150, dateFormat = "yyyy-MM-dd HH:mm")
    private Date publishTime;

    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "有效期至", width = 120, dateFormat = "yyyy-MM-dd")
    private Date expireDate;

    @Excel(name = "状态", dictType = "oa_notice_status")
    private String status;

    private String attachment;

    private String delFlag;

    public Long getNoticeId() { return noticeId; }
    public void setNoticeId(Long noticeId) { this.noticeId = noticeId; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }
    public String getNoticeType() { return noticeType; }
    public void setNoticeType(String noticeType) { this.noticeType = noticeType; }
    public String getPriority() { return priority; }
    public void setPriority(String priority) { this.priority = priority; }
    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }
    public String getPublishDept() { return publishDept; }
    public void setPublishDept(String publishDept) { this.publishDept = publishDept; }
    public String getPublisher() { return publisher; }
    public void setPublisher(String publisher) { this.publisher = publisher; }
    public Date getPublishTime() { return publishTime; }
    public void setPublishTime(Date publishTime) { this.publishTime = publishTime; }
    public Date getExpireDate() { return expireDate; }
    public void setExpireDate(Date expireDate) { this.expireDate = expireDate; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getAttachment() { return attachment; }
    public void setAttachment(String attachment) { this.attachment = attachment; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
