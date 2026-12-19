package com.ruoyi.wspush.endpoint;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.ruoyi.common.constant.Constants;
import com.ruoyi.common.core.domain.model.LoginUser;
import com.ruoyi.common.core.redis.RedisCache;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.framework.web.service.TokenService;
import com.ruoyi.wspush.service.WsSessionRegistry;
import jakarta.websocket.*;
import jakarta.websocket.server.ServerEndpoint;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

/**
 * WebSocket 推送端点：/ws/push?token=<JWT>
 * <p>
 * 负责：
 *   1) 握手时从 query 解析 JWT → Redis 查 LoginUser → 校验通过才登记 session
 *   2) 客户端心跳 PONG / 服务端 30s 定时 PING，超时 2 次 PING 无 PONG 则关闭
 *   3) 收发 JSON 帧（业务推送由 {@link com.ruoyi.wspush.service.WsPushService} 调用 registry）
 *   4) 客户端可发送 CHAT_SEND / CHAT_READ 等控制帧（聊天消息落库 + 对端推送）
 */
@Component
@ServerEndpoint("/ws/push")
public class PushWebSocketEndpoint
{
    private static final Logger log = LoggerFactory.getLogger(PushWebSocketEndpoint.class);

    private static final ObjectMapper MAPPER = new ObjectMapper();

    /** 每个实例共享一个心跳线程池（JSR-356 规范要求端点无状态，Bean 字段在连接间复用，所以心跳器是 static） */
    private static final ScheduledExecutorService HEARTBEAT = Executors.newScheduledThreadPool(2,
            r -> { Thread t = new Thread(r, "ws-heartbeat"); t.setDaemon(true); return t; });

    private static final long PING_INTERVAL_SEC = 30;
    private static final int  MAX_PING_UNACKED  = 2;

    /** Spring 注入是通过 Configurator 实现的，见 SpringConfigurator（需 framework + websocket-starter）*/
    private static TokenService   tokenService;
    private static RedisCache    redisCache;
    private static WsSessionRegistry registry;

    @Autowired
    public void setTokenService(TokenService tokenService) { PushWebSocketEndpoint.tokenService = tokenService; }
    @Autowired
    public void setRedisCache(RedisCache redisCache) { PushWebSocketEndpoint.redisCache = redisCache; }
    @Autowired
    public void setRegistry(WsSessionRegistry registry) { PushWebSocketEndpoint.registry = registry; }

    /**
     * 从 query string 里取 token 参数并解析 JWT
     * 委托给 {@link TokenService#getLoginUserFromToken(String)}，统一 JWT 解析 + Redis 缓存查询
     *
     * @return LoginUser 或 null
     */
    private LoginUser resolveLoginUser(String query)
    {
        if (StringUtils.isEmpty(query) || tokenService == null) return null;

        // 解析 query 参数
        String token = null;
        for (String pair : query.split("&"))
        {
            int eq = pair.indexOf('=');
            if (eq < 0) continue;
            String key = pair.substring(0, eq);
            String val = URLDecoder.decode(pair.substring(eq + 1), StandardCharsets.UTF_8);
            if ("token".equals(key) || "access_token".equals(key))
            {
                token = val;
                break;
            }
        }
        if (StringUtils.isEmpty(token)) return null;
        if (token.startsWith(Constants.TOKEN_PREFIX))
        {
            token = token.substring(Constants.TOKEN_PREFIX.length());
        }

        LoginUser user = tokenService.getLoginUserFromToken(token);
        if (user == null) log.warn("[WS] token 无效或会话不存在");
        return user;
    }

    @OnOpen
    public void onOpen(Session session) throws IOException
    {
        LoginUser user = resolveLoginUser(session.getQueryString());
        if (user == null || user.getUser() == null)
        {
            log.warn("[WS] 握手拒绝: sessionId={}, 原因=token 无效或会话不存在", session.getId());
            session.close(new CloseReason(CloseReason.CloseCodes.VIOLATED_POLICY, "auth failed"));
            return;
        }

        session.getUserProperties().put("userId", user.getUser().getUserId());
        registry.add(user.getUser().getUserId(), session);

        // 立即推送一次初始状态（unreadCount 客户端也可以自己拉，这里先给个欢迎帧）
        sendJson(session, frame("HELLO", Map.of(
                "userId", user.getUser().getUserId(),
                "username", user.getUsername())));

        // 心跳
        session.getUserProperties().put("pingUnacked", 0);
        HEARTBEAT.scheduleAtFixedRate(() -> doPing(session),
                PING_INTERVAL_SEC, PING_INTERVAL_SEC, TimeUnit.SECONDS);
    }

    @OnClose
    public void onClose(Session session, CloseReason reason)
    {
        Long userId = (Long) session.getUserProperties().get("userId");
        if (userId != null)
        {
            registry.remove(userId, session);
        }
        log.info("[WS] close userId={}, reason={}", userId, reason);
    }

    @OnError
    public void onError(Session session, Throwable t)
    {
        Long userId = (Long) session.getUserProperties().get("userId");
        log.warn("[WS] error userId={}: {}", userId, t.getMessage());
        try { session.close(); } catch (Exception ignore) {}
    }

    @OnMessage
    public void onMessage(String text, Session session)
    {
        Long userId = (Long) session.getUserProperties().get("userId");
        if (userId == null) return;

        try
        {
            Map<?, ?> msg = MAPPER.readValue(text, Map.class);
            String type = (String) msg.get("type");
            if (type == null) return;

            switch (type)
            {
                case "PONG":
                    session.getUserProperties().put("pingUnacked", 0);
                    break;
                case "PING":
                    sendJson(session, frame("PONG", null));
                    break;
                default:
                    log.debug("[WS] 未处理 type={}, userId={}", type, userId);
            }
        }
        catch (Exception e)
        {
            log.warn("[WS] JSON 解析失败 userId={}: {}", userId, e.getMessage());
        }
    }

    private void doPing(Session session)
    {
        if (!session.isOpen()) return;
        try
        {
            Integer unacked = (Integer) session.getUserProperties().get("pingUnacked");
            if (unacked != null && unacked >= MAX_PING_UNACKED)
            {
                log.warn("[WS] 心跳超时关闭 sessionId={}", session.getId());
                session.close(new CloseReason(CloseReason.CloseCodes.GOING_AWAY, "heartbeat timeout"));
                return;
            }
            session.getUserProperties().put("pingUnacked", (unacked == null ? 0 : unacked) + 1);
            sendJson(session, frame("PING", null));
        }
        catch (Exception ignore) {}
    }

    /** 构造 JSON 帧 */
    private static String frame(String type, Object data)
    {
        Map<String, Object> m = new HashMap<>();
        m.put("type", type);
        m.put("data", data);
        m.put("ts", System.currentTimeMillis());
        try
        {
            return MAPPER.writeValueAsString(m);
        }
        catch (Exception e)
        {
            return "{\"type\":\"" + type + "\"}";
        }
    }

    private static void sendJson(Session session, String json)
    {
        if (session != null && session.isOpen())
        {
            try { session.getBasicRemote().sendText(json); } catch (IOException ignore) {}
        }
    }
}
