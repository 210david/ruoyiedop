package com.ruoyi.wspush.domain;

import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 聊天消息 sys_chat_message
 */
public class SysChatMessage extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long msgId;
    private Long sessionId;
    private Long fromUser;
    private Long toUser;
    private String content;
    /** 1文本 2图片 */
    private Integer msgType;
    private Integer isRead;

    /** 非表字段：发送方用户名 */
    private String fromUserName;

    public Long getMsgId() { return msgId; }
    public void setMsgId(Long msgId) { this.msgId = msgId; }
    public Long getSessionId() { return sessionId; }
    public void setSessionId(Long sessionId) { this.sessionId = sessionId; }
    public Long getFromUser() { return fromUser; }
    public void setFromUser(Long fromUser) { this.fromUser = fromUser; }
    public Long getToUser() { return toUser; }
    public void setToUser(Long toUser) { this.toUser = toUser; }
    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }
    public Integer getMsgType() { return msgType; }
    public void setMsgType(Integer msgType) { this.msgType = msgType; }
    public Integer getIsRead() { return isRead; }
    public void setIsRead(Integer isRead) { this.isRead = isRead; }
    public String getFromUserName() { return fromUserName; }
    public void setFromUserName(String fromUserName) { this.fromUserName = fromUserName; }
}
