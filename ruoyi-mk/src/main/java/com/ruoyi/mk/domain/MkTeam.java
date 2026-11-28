package com.ruoyi.mk.domain;

import java.util.Date;
import java.util.List;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 销售团队对象 mk_team
 *
 * @author ruoyi
 */
public class MkTeam extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 团队ID */
    private Long teamId;

    /** 团队编号 */
    @Excel(name = "团队编号")
    private String teamNo;

    /** 团队名称 */
    @Excel(name = "团队名称")
    private String teamName;

    /** 团队类型（字典 marketing_team_type） */
    @Excel(name = "团队类型", dictType = "marketing_team_type")
    private String teamType;

    /** 团队负责人ID */
    private Long leaderId;

    /** 团队负责人名称 */
    @Excel(name = "团队负责人")
    private String leaderName;

    /** 所属部门ID */
    private Long deptId;

    /** 所属部门名称 */
    @Excel(name = "所属部门")
    private String deptName;

    /** 成员数量 */
    private Integer memberCount;

    /** 成立日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "成立日期", width = 30, dateFormat = "yyyy-MM-dd")
    private Date beginDate;

    /** 团队目标 */
    private String goal;

    /** 团队状态（0启用 1停用） */
    @Excel(name = "团队状态", dictType = "sys_normal_disable")
    private String teamStatus;

    /** 删除标志 */
    private String delFlag;

    /** 成员列表 */
    private List<MkTeamMember> memberList;

    public Long getTeamId() { return teamId; }
    public void setTeamId(Long teamId) { this.teamId = teamId; }
    public String getTeamNo() { return teamNo; }
    public void setTeamNo(String teamNo) { this.teamNo = teamNo; }
    public String getTeamName() { return teamName; }
    public void setTeamName(String teamName) { this.teamName = teamName; }
    public String getTeamType() { return teamType; }
    public void setTeamType(String teamType) { this.teamType = teamType; }
    public Long getLeaderId() { return leaderId; }
    public void setLeaderId(Long leaderId) { this.leaderId = leaderId; }
    public String getLeaderName() { return leaderName; }
    public void setLeaderName(String leaderName) { this.leaderName = leaderName; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public String getDeptName() { return deptName; }
    public void setDeptName(String deptName) { this.deptName = deptName; }
    public Integer getMemberCount() { return memberCount; }
    public void setMemberCount(Integer memberCount) { this.memberCount = memberCount; }
    public Date getBeginDate() { return beginDate; }
    public void setBeginDate(Date beginDate) { this.beginDate = beginDate; }
    public String getGoal() { return goal; }
    public void setGoal(String goal) { this.goal = goal; }
    public String getTeamStatus() { return teamStatus; }
    public void setTeamStatus(String teamStatus) { this.teamStatus = teamStatus; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public List<MkTeamMember> getMemberList() { return memberList; }
    public void setMemberList(List<MkTeamMember> memberList) { this.memberList = memberList; }
}
