package com.ruoyi.wspush.domain;

import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 聊天会话 sys_chat_session（一对一）
 */
public class SysChatSession extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long sessionId;
    private Long user1Id;
    private Long user2Id;
    private Long lastMsgId;
    private java.util.Date lastMsgTime;
    private Integer user1Unread;
    private Integer user2Unread;

    /** 非表字段：对方用户名（前端展示） */
    private String partnerName;
    /** 非表字段：最新消息内容（前端展示） */
    private String lastMsgContent;

    public Long getSessionId() { return sessionId; }
    public void setSessionId(Long sessionId) { this.sessionId = sessionId; }
    public Long getUser1Id() { return user1Id; }
    public void setUser1Id(Long user1Id) { this.user1Id = user1Id; }
    public Long getUser2Id() { return user2Id; }
    public void setUser2Id(Long user2Id) { this.user2Id = user2Id; }
    public Long getLastMsgId() { return lastMsgId; }
    public void setLastMsgId(Long lastMsgId) { this.lastMsgId = lastMsgId; }
    public java.util.Date getLastMsgTime() { return lastMsgTime; }
    public void setLastMsgTime(java.util.Date lastMsgTime) { this.lastMsgTime = lastMsgTime; }
    public Integer getUser1Unread() { return user1Unread; }
    public void setUser1Unread(Integer user1Unread) { this.user1Unread = user1Unread; }
    public Integer getUser2Unread() { return user2Unread; }
    public void setUser2Unread(Integer user2Unread) { this.user2Unread = user2Unread; }
    public String getPartnerName() { return partnerName; }
    public void setPartnerName(String partnerName) { this.partnerName = partnerName; }
    public String getLastMsgContent() { return lastMsgContent; }
    public void setLastMsgContent(String lastMsgContent) { this.lastMsgContent = lastMsgContent; }
}
