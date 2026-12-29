package com.ruoyi.system.service.impl;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.system.domain.SysPushSubscription;
import com.ruoyi.system.mapper.SysPushSubscriptionMapper;
import com.ruoyi.system.service.ISysConfigService;
import com.ruoyi.system.service.ISysPushService;

import nl.martijndwars.webpush.Encoding;
import nl.martijndwars.webpush.Notification;
import nl.martijndwars.webpush.PushService;
import nl.martijndwars.webpush.Subscription;

import jakarta.annotation.PreDestroy;

/**
 * 移动端 Web Push 推送服务
 *
 * 消息落库（MessageHelper.sendMessage* → sys_message）后调用 {@link #pushToUserAsync}，
 * 通过 VAPID Web Push 把消息推送到该用户已订阅的浏览器/添加到主屏的 PWA，
 * App 未打开时也能收到系统级通知；未配置 VAPID 密钥或推送关闭时静默跳过。
 *
 * HTTP 发送用 PushService.preparePost 产出加密+签名的请求体后，
 * 由 JDK HttpClient 发出（避免引入 netty 等额外传输依赖）。
 *
 * @author ruoyi
 */
@Service
public class SysPushServiceImpl implements ISysPushService
{
    private static final Logger log = LoggerFactory.getLogger(SysPushServiceImpl.class);

    /** VAPID 配置参数键（与 sql/upgrade_20261217_mobile_web_push.sql 对应） */
    public static final String CONFIG_KEY_VAPID_PUBLIC = "app.mobile.push.vapid.public";
    public static final String CONFIG_KEY_VAPID_PRIVATE = "app.mobile.push.vapid.private";
    public static final String CONFIG_KEY_PUSH_ENABLED = "app.mobile.push.enabled";

    /** 推送过期端点状态码：订阅已不存在/已过期，收到即停用该订阅 */
    private static final int HTTP_GONE = 410;

    @Autowired
    private ISysConfigService configService;

    @Autowired
    private SysPushSubscriptionMapper subscriptionMapper;

    /** 加密较重（ECDH+AES-GCM），用独立小线程池异步发送，不占用业务线程 */
    private final ExecutorService pushExecutor = Executors.newFixedThreadPool(2, r -> {
        Thread t = new Thread(r, "web-push-sender");
        t.setDaemon(true);
        return t;
    });

    private final HttpClient httpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(10))
            .build();

    /** 是否启用移动端推送（sys_config app.mobile.push.enabled） */
    @Override
    public boolean isPushEnabled()
    {
        String value = configService.selectConfigByKey(CONFIG_KEY_PUSH_ENABLED);
        return !"N".equalsIgnoreCase(value);
    }

    /** VAPID 公钥（下发前端 subscription 选项用）；未配置返回空 */
    @Override
    public String getVapidPublicKey()
    {
        String key = configService.selectConfigByKey(CONFIG_KEY_VAPID_PUBLIC);
        return key == null ? "" : key.trim();
    }

    /**
     * 消息落库后异步推送给指定用户（上线推送用，指定接收人）
     */
    @Override
    public void pushToUserAsync(Long userId, String title, String body, String redirectUrl)
    {
        submit(userId, title, body, redirectUrl);
    }

    /**
     * 消息落库后异步推送给指定角色（角色消息；只推已订阅该消息角色可见的用户）
     */
    @Override
    public void pushToRoleAsync(String recipientRoleKey, String title, String body, String redirectUrl)
    {
        if (StringUtils.isEmpty(recipientRoleKey))
        {
            // recipientRoleKey 为空 = 全员消息，推给全部已订阅用户
            pushExecutor.execute(() -> {
                try
                {
                    if (!isPushEnabled())
                    {
                        return;
                    }
                    List<Long> userIds = subscriptionMapper.selectEnabledUserIds();
                    if (userIds != null)
                    {
                        for (Long userId : userIds)
                        {
                            pushToUser(userId, title, body, redirectUrl);
                        }
                    }
                }
                catch (Exception e)
                {
                    log.warn("Web Push 全员推送异常：title={}", title, e);
                }
            });
            return;
        }
        pushExecutor.execute(() -> {
            try
            {
                if (!isPushEnabled())
                {
                    return;
                }
                List<Long> userIds = subscriptionMapper.selectEnabledUserIdsByRoleKey(recipientRoleKey);
                if (userIds == null || userIds.isEmpty())
                {
                    return;
                }
                for (Long userId : userIds)
                {
                    pushToUser(userId, title, body, redirectUrl);
                }
            }
            catch (Exception e)
            {
                log.warn("Web Push 角色推送异常：roleKey={}, title={}", recipientRoleKey, title, e);
            }
        });
    }

    private void submit(Long userId, String title, String body, String redirectUrl)
    {
        if (userId == null)
        {
            return;
        }
        pushExecutor.execute(() -> {
            try
            {
                pushToUser(userId, title, body, redirectUrl);
            }
            catch (Exception e)
            {
                // 推送失败不影响主流程
                log.warn("Web Push 推送异常：userId={}, title={}", userId, title, e);
            }
        });
    }

    /** 同步推送单个用户全部启用中的订阅；失效端点自动停用 */
    private void pushToUser(Long userId, String title, String body, String redirectUrl)
    {
        if (!isPushEnabled())
        {
            return;
        }
        PushService pushService = buildPushService();
        if (pushService == null)
        {
            // VAPID 未配置：首次部署未执行增量 SQL，静默跳过
            return;
        }
        List<SysPushSubscription> subs = subscriptionMapper.selectEnabledByUserId(userId);
        if (subs == null || subs.isEmpty())
        {
            return;
        }
        String payload = buildPayload(title, body, redirectUrl);
        for (SysPushSubscription sub : subs)
        {
            try
            {
                sendOne(pushService, sub, payload);
                subscriptionMapper.updateLastPushTime(sub.getId());
            }
            catch (org.jose4j.lang.JoseException | java.security.GeneralSecurityException | java.io.IOException e)
            {
                log.warn("Web Push 加密/请求构造失败：userId={}, id={}", userId, sub.getId(), e);
            }
            catch (InterruptedException e)
            {
                Thread.currentThread().interrupt();
                return;
            }
            catch (PushHttpException e)
            {
                if (e.statusCode == HTTP_GONE || e.statusCode == 404)
                {
                    // 订阅已失效：停用，不再重试
                    subscriptionMapper.markDisabled(sub.getId());
                    log.info("Web Push 订阅已失效并停用：userId={}, id={}, status={}", userId, sub.getId(), e.statusCode);
                }
                else
                {
                    log.warn("Web Push 发送失败：userId={}, id={}, status={}", userId, sub.getId(), e.statusCode);
                }
            }
        }
    }

    /** 构造并校验 PushService（VAPID 未配置时返回 null） */
    private PushService buildPushService()
    {
        String publicKey = getVapidPublicKey();
        String privateKey = configService.selectConfigByKey(CONFIG_KEY_VAPID_PRIVATE);
        if (StringUtils.isEmpty(publicKey) || StringUtils.isEmpty(privateKey))
        {
            return null;
        }
        try
        {
            // 注册 BC provider（web-push 5.x 的 ECDH 加密依赖 "BC" provider）
            java.security.Security.addProvider(new org.bouncycastle.jce.provider.BouncyCastleProvider());
            PushService pushService = new PushService(publicKey, privateKey);
            pushService.setSubject("mailto:edop@example.com");
            return pushService;
        }
        catch (java.security.GeneralSecurityException e)
        {
            log.error("VAPID 密钥无效，推送停用：检查 sys_config {} / {}", CONFIG_KEY_VAPID_PUBLIC, CONFIG_KEY_VAPID_PRIVATE, e);
            return null;
        }
    }

    /** 用 PushService.prepareRequest 加密签名，得到 url/headers/body 后用 JDK HttpClient 发送 */
    private void sendOne(PushService pushService, SysPushSubscription sub, String payload)
            throws java.security.GeneralSecurityException, java.io.IOException,
            org.jose4j.lang.JoseException, InterruptedException, PushHttpException
    {
        Subscription subscription = new Subscription(sub.getEndpoint(),
                new Subscription.Keys(sub.getP256dh(), sub.getAuth()));
        Notification notification = new Notification(subscription, payload);
        // preparePost 返回 Apache HttpPost：取 URI/头/加密后的请求体，再用 JDK HttpClient 发送
        org.apache.http.client.methods.HttpPost post = pushService.preparePost(notification, Encoding.AES128GCM);
        HttpRequest.Builder builder = HttpRequest.newBuilder()
                .uri(URI.create(post.getURI().toString()))
                .timeout(Duration.ofSeconds(15))
                .POST(HttpRequest.BodyPublishers.ofByteArray(post.getEntity().getContent().readAllBytes()));
        for (org.apache.http.Header header : post.getAllHeaders())
        {
            builder.header(header.getName(), header.getValue());
        }
        HttpResponse<byte[]> response = httpClient.send(builder.build(), HttpResponse.BodyHandlers.ofByteArray());
        int status = response.statusCode();
        if (status < 200 || status >= 300)
        {
            throw new PushHttpException(status);
        }
    }

    /** 推送 payload：JSON（title/body/url），SW showNotification 消费 */
    private String buildPayload(String title, String body, String redirectUrl)
    {
        StringBuilder json = new StringBuilder(128);
        json.append('{');
        appendJsonField(json, "title", title, true);
        appendJsonField(json, "body", body, true);
        appendJsonField(json, "url", redirectUrl, true);
        json.append('}');
        return json.toString();
    }

    private void appendJsonField(StringBuilder json, String name, String value, boolean hasPrefix)
    {
        if (StringUtils.isEmpty(value))
        {
            return;
        }
        if (hasPrefix && json.length() > 1)
        {
            json.append(',');
        }
        json.append('"').append(name).append("\":\"")
            .append(value.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n").replace("\r", "\\r"))
            .append('"');
    }

    /** 非 2xx 响应（携带状态码供失效清理判断） */
    private static class PushHttpException extends Exception
    {
        private static final long serialVersionUID = 1L;
        final int statusCode;

        PushHttpException(int statusCode)
        {
            super("push service status " + statusCode);
            this.statusCode = statusCode;
        }
    }

    @PreDestroy
    public void shutdown()
    {
        pushExecutor.shutdown();
    }
}
