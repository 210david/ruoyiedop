package com.ruoyi.system.domain;

import java.io.Serializable;

/**
 * 移动端 Web Push 订阅记录（sys_push_subscription，每设备一行）
 *
 * @author ruoyi
 */
public class SysPushSubscription implements Serializable
{
    private static final long serialVersionUID = 1L;

    /** 主键 */
    private Long id;

    /** 用户ID */
    private Long userId;

    /** 推送端点URL（push service 分配，设备唯一） */
    private String endpoint;

    /** 客户端公钥（Base64URL） */
    private String p256dh;

    /** 认证密钥（Base64URL） */
    private String auth;

    /** 订阅时的 UA */
    private String userAgent;

    /** 状态（1启用 0已失效） */
    private String status;

    /** 订阅时间 */
    private java.util.Date createTime;

    /** 最近一次推送时间 */
    private java.util.Date lastPushTime;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }

    public String getEndpoint() { return endpoint; }
    public void setEndpoint(String endpoint) { this.endpoint = endpoint; }

    public String getP256dh() { return p256dh; }
    public void setP256dh(String p256dh) { this.p256dh = p256dh; }

    public String getAuth() { return auth; }
    public void setAuth(String auth) { this.auth = auth; }

    public String getUserAgent() { return userAgent; }
    public void setUserAgent(String userAgent) { this.userAgent = userAgent; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public java.util.Date getCreateTime() { return createTime; }
    public void setCreateTime(java.util.Date createTime) { this.createTime = createTime; }

    public java.util.Date getLastPushTime() { return lastPushTime; }
    public void setLastPushTime(java.util.Date lastPushTime) { this.lastPushTime = lastPushTime; }
}
