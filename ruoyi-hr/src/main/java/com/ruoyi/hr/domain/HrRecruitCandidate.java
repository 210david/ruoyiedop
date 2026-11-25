package com.ruoyi.hr.domain;

import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotBlank;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 招聘候选人对象 hr_recruit_candidate
 */
public class HrRecruitCandidate extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long candidateId;

    @Excel(name = "候选人编号")
    private String candidateCode;

    @NotBlank(message = "候选人姓名不能为空")
    @Excel(name = "候选人姓名")
    private String candidateName;

    @Excel(name = "应聘岗位")
    private String postName;

    @Excel(name = "联系电话")
    private String phone;

    @Excel(name = "电子邮箱")
    private String email;

    @Excel(name = "学历", dictType = "hr_education")
    private String education;

    @Excel(name = "工作年限")
    private Integer workYears;

    @Excel(name = "来源渠道", dictType = "hr_recruit_channel")
    private String channel;

    @Excel(name = "期望薪资")
    private String expectedSalary;

    @JsonFormat(pattern = "yyyy-MM-dd HH:mm")
    @Excel(name = "面试时间", width = 130, dateFormat = "yyyy-MM-dd HH:mm")
    private Date interviewTime;

    @Excel(name = "面试结果", dictType = "hr_recruit_result")
    private String interviewResult;

    @Excel(name = "状态", dictType = "hr_recruit_candidate_status")
    private String status;

    private String attachment;

    private String delFlag;

    public Long getCandidateId() { return candidateId; }
    public void setCandidateId(Long candidateId) { this.candidateId = candidateId; }
    public String getCandidateCode() { return candidateCode; }
    public void setCandidateCode(String candidateCode) { this.candidateCode = candidateCode; }
    public String getCandidateName() { return candidateName; }
    public void setCandidateName(String candidateName) { this.candidateName = candidateName; }
    public String getPostName() { return postName; }
    public void setPostName(String postName) { this.postName = postName; }
    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
    public String getEducation() { return education; }
    public void setEducation(String education) { this.education = education; }
    public Integer getWorkYears() { return workYears; }
    public void setWorkYears(Integer workYears) { this.workYears = workYears; }
    public String getChannel() { return channel; }
    public void setChannel(String channel) { this.channel = channel; }
    public String getExpectedSalary() { return expectedSalary; }
    public void setExpectedSalary(String expectedSalary) { this.expectedSalary = expectedSalary; }
    public Date getInterviewTime() { return interviewTime; }
    public void setInterviewTime(Date interviewTime) { this.interviewTime = interviewTime; }
    public String getInterviewResult() { return interviewResult; }
    public void setInterviewResult(String interviewResult) { this.interviewResult = interviewResult; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getAttachment() { return attachment; }
    public void setAttachment(String attachment) { this.attachment = attachment; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
