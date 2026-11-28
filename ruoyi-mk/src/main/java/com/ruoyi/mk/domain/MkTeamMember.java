package com.ruoyi.mk.domain;

import java.io.Serializable;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;

/**
 * 销售团队成员对象 mk_team_member
 *
 * @author ruoyi
 */
public class MkTeamMember implements Serializable
{
    private static final long serialVersionUID = 1L;

    /** 成员ID */
    private Long memberId;

    /** 团队ID */
    private Long teamId;

    /** 成员用户ID */
    private Long userId;

    /** 成员名称 */
    private String userName;

    /** 团队角色（0队长 1成员） */
    private String memberRole;

    /** 加入日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    private Date joinDate;

    /** 职责分工 */
    private String duty;

    /** 删除标志 */
    private String delFlag;

    /** 备注 */
    private String remark;

    public Long getMemberId() { return memberId; }
    public void setMemberId(Long memberId) { this.memberId = memberId; }
    public Long getTeamId() { return teamId; }
    public void setTeamId(Long teamId) { this.teamId = teamId; }
    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }
    public String getUserName() { return userName; }
    public void setUserName(String userName) { this.userName = userName; }
    public String getMemberRole() { return memberRole; }
    public void setMemberRole(String memberRole) { this.memberRole = memberRole; }
    public Date getJoinDate() { return joinDate; }
    public void setJoinDate(Date joinDate) { this.joinDate = joinDate; }
    public String getDuty() { return duty; }
    public void setDuty(String duty) { this.duty = duty; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public String getRemark() { return remark; }
    public void setRemark(String remark) { this.remark = remark; }
}
