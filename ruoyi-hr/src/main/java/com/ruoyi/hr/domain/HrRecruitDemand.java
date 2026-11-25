package com.ruoyi.hr.domain;

import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 招聘需求对象 hr_recruit_demand
 */
public class HrRecruitDemand extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long demandId;

    @Excel(name = "需求编号")
    private String demandCode;

    @NotBlank(message = "岗位名称不能为空")
    @Excel(name = "岗位名称")
    private String postName;

    @Excel(name = "招聘部门")
    private String deptName;

    @NotNull(message = "招聘人数不能为空")
    @Excel(name = "招聘人数")
    private Integer headcount;

    @Excel(name = "岗位类型", dictType = "hr_recruit_post_type")
    private String postType;

    @Excel(name = "薪资范围")
    private String salaryRange;

    @Excel(name = "工作地点")
    private String workPlace;

    @Excel(name = "任职要求")
    private String requirement;

    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "发布日期", width = 120, dateFormat = "yyyy-MM-dd")
    private Date publishDate;

    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "截止日期", width = 120, dateFormat = "yyyy-MM-dd")
    private Date deadline;

    @Excel(name = "状态", dictType = "hr_recruit_demand_status")
    private String status;

    private String attachment;

    private String delFlag;

    public Long getDemandId() { return demandId; }
    public void setDemandId(Long demandId) { this.demandId = demandId; }
    public String getDemandCode() { return demandCode; }
    public void setDemandCode(String demandCode) { this.demandCode = demandCode; }
    public String getPostName() { return postName; }
    public void setPostName(String postName) { this.postName = postName; }
    public String getDeptName() { return deptName; }
    public void setDeptName(String deptName) { this.deptName = deptName; }
    public Integer getHeadcount() { return headcount; }
    public void setHeadcount(Integer headcount) { this.headcount = headcount; }
    public String getPostType() { return postType; }
    public void setPostType(String postType) { this.postType = postType; }
    public String getSalaryRange() { return salaryRange; }
    public void setSalaryRange(String salaryRange) { this.salaryRange = salaryRange; }
    public String getWorkPlace() { return workPlace; }
    public void setWorkPlace(String workPlace) { this.workPlace = workPlace; }
    public String getRequirement() { return requirement; }
    public void setRequirement(String requirement) { this.requirement = requirement; }
    public Date getPublishDate() { return publishDate; }
    public void setPublishDate(Date publishDate) { this.publishDate = publishDate; }
    public Date getDeadline() { return deadline; }
    public void setDeadline(Date deadline) { this.deadline = deadline; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getAttachment() { return attachment; }
    public void setAttachment(String attachment) { this.attachment = attachment; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
