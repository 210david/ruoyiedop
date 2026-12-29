package com.ruoyi.appapi.controller;

import java.util.LinkedHashMap;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ruoyi.appapi.controller.AppPushController.PushSubscribeBody;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.system.domain.SysPushSubscription;
import com.ruoyi.system.mapper.SysPushSubscriptionMapper;
import com.ruoyi.system.service.ISysPushService;

import jakarta.servlet.http.HttpServletRequest;

/**
 * 移动端 Web Push 订阅管理
 *
 * 前端（PWA Service Worker）调用 pushManager.subscribe 后，
 * 把端点与密钥登记到 sys_push_subscription；后端消息落库后经 VAPID 推送。
 * 端点全局唯一（同一浏览器重复订阅覆盖更新），退订按当前用户 + 端点删除（防越权）。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/app-api/push")
public class AppPushController
{
    @Autowired
    private ISysPushService pushService;

    @Autowired
    private SysPushSubscriptionMapper subscriptionMapper;

    /**
     * 订阅参数体（与浏览器 PushSubscription JSON 对齐）
     * {"endpoint":"https://fcm.googleapis.com/...","keys":{"p256dh":"...","auth":"..."}}
     */
    public static class PushSubscribeBody
    {
        private String endpoint;
        private Keys keys;

        public String getEndpoint() { return endpoint; }
        public void setEndpoint(String endpoint) { this.endpoint = endpoint; }
        public Keys getKeys() { return keys; }
        public void setKeys(Keys keys) { this.keys = keys; }

        public static class Keys
        {
            private String p256dh;
            private String auth;

            public String getP256dh() { return p256dh; }
            public void setP256dh(String p256dh) { this.p256dh = p256dh; }
            public String getAuth() { return auth; }
            public void setAuth(String auth) { this.auth = auth; }
        }
    }

    /**
     * 获取订阅前置信息：推送开关 + VAPID 公钥
     * 关闭或未配置时前端不出「开启通知」入口
     */
    @GetMapping("/config")
    public AjaxResult config()
    {
        Map<String, Object> data = new LinkedHashMap<>();
        boolean enabled = pushService.isPushEnabled();
        String publicKey = pushService.getVapidPublicKey();
        data.put("enabled", enabled && StringUtils.isNotEmpty(publicKey));
        data.put("publicKey", publicKey);
        return AjaxResult.success(data);
    }

    /**
     * 登记订阅（幂等：同一端点重复订阅刷新密钥并重新启用）
     */
    @PostMapping("/subscribe")
    public AjaxResult subscribe(@RequestBody PushSubscribeBody body, HttpServletRequest request)
    {
        if (body == null || StringUtils.isEmpty(body.getEndpoint())
                || body.getKeys() == null
                || StringUtils.isEmpty(body.getKeys().getP256dh())
                || StringUtils.isEmpty(body.getKeys().getAuth()))
        {
            return AjaxResult.error("订阅参数不完整");
        }
        if (body.getEndpoint().length() > 500
                || body.getKeys().getP256dh().length() > 200
                || body.getKeys().getAuth().length() > 100)
        {
            return AjaxResult.error("订阅参数超长");
        }
        Long userId = SecurityUtils.getUserId();
        SysPushSubscription existing = subscriptionMapper.selectByEndpoint(body.getEndpoint());
        if (existing != null && !existing.getUserId().equals(userId))
        {
            // 端点被其他账号占用（同一浏览器换账号登录）：抢占给当前用户
            subscriptionMapper.deleteByEndpoint(body.getEndpoint());
            existing = null;
        }
        SysPushSubscription sub = new SysPushSubscription();
        sub.setUserId(userId);
        sub.setEndpoint(body.getEndpoint());
        sub.setP256dh(body.getKeys().getP256dh());
        sub.setAuth(body.getKeys().getAuth());
        String ua = request.getHeader("User-Agent");
        sub.setUserAgent(ua != null && ua.length() > 300 ? ua.substring(0, 300) : ua);
        if (existing == null)
        {
            subscriptionMapper.insertSubscription(sub);
        }
        else
        {
            subscriptionMapper.reactivateSubscription(sub);
        }
        return AjaxResult.success();
    }

    /**
     * 退订（按当前用户 + 端点删除，防越权）
     */
    @DeleteMapping("/unsubscribe")
    public AjaxResult unsubscribe(@RequestBody PushSubscribeBody body)
    {
        if (body == null || StringUtils.isEmpty(body.getEndpoint()))
        {
            return AjaxResult.error("参数不完整");
        }
        subscriptionMapper.deleteByUserIdAndEndpoint(SecurityUtils.getUserId(), body.getEndpoint());
        return AjaxResult.success();
    }
}
