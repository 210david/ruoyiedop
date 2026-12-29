package com.ruoyi.system.service;

import java.util.List;

/**
 * 移动端 Web Push 推送服务接口
 *
 * 消息落库后调用，把 sys_message 同步推送到用户已订阅的设备（Web Push/VAPID）。
 *
 * @author ruoyi
 */
public interface ISysPushService
{
    /** 是否启用移动端推送 */
    public boolean isPushEnabled();

    /** VAPID 公钥（下发前端用）；未配置返回空串 */
    public String getVapidPublicKey();

    /** 异步推送给指定用户（上线推送用，指定接收人） */
    public void pushToUserAsync(Long userId, String title, String body, String redirectUrl);

    /** 异步推送给拥有指定角色的已订阅用户（角色消息） */
    public void pushToRoleAsync(String recipientRoleKey, String title, String body, String redirectUrl);
}
