package com.ruoyi.wspush.service;

import jakarta.websocket.Session;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * WebSocket 会话注册表（线程安全）
 * <p>
 * Key: userId   (Long)
 * Value: 该用户所有打开的 WebSocket Session 集合（同一账号多端登录）
 * <p>
 * 单节点内存存储，简单够用。如需多节点广播，配合 Redis pub/sub 即可。
 */
@Component
public class WsSessionRegistry
{
    private static final Logger log = LoggerFactory.getLogger(WsSessionRegistry.class);

    /** userId → sessions */
    private final Map<Long, Set<Session>> sessions = new ConcurrentHashMap<>();

    public void add(Long userId, Session session)
    {
        sessions.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet()).add(session);
        log.info("[WS] 用户 {} 连接, sessionId={}, 当前连接数={}", userId, session.getId(), sessions.get(userId).size());
    }

    public void remove(Long userId, Session session)
    {
        Set<Session> set = sessions.get(userId);
        if (set != null)
        {
            set.remove(session);
            if (set.isEmpty())
            {
                sessions.remove(userId);
            }
        }
        log.info("[WS] 用户 {} 断开, sessionId={}", userId, session.getId());
    }

    /**
     * 向指定用户推送消息（其所有在线 session 都会收到）
     *
     * @return 成功投递的 session 数量
     */
    public int sendToUser(Long userId, String json)
    {
        Set<Session> set = sessions.get(userId);
        if (set == null || set.isEmpty())
        {
            return 0;
        }
        int ok = 0;
        for (Session s : set)
        {
            if (s != null && s.isOpen())
            {
                try
                {
                    s.getBasicRemote().sendText(json);
                    ok++;
                }
                catch (IOException e)
                {
                    log.warn("[WS] 推送失败 userId={} sessionId={}: {}", userId, s.getId(), e.getMessage());
                }
            }
        }
        return ok;
    }

    /**
     * 广播给所有在线用户
     */
    public void broadcast(String json)
    {
        sessions.keySet().forEach(uid -> sendToUser(uid, json));
    }

    public boolean isOnline(Long userId)
    {
        Set<Session> set = sessions.get(userId);
        return set != null && !set.isEmpty();
    }

    public int onlineUserCount()
    {
        return sessions.size();
    }

    /** 返回当前所有在线的 userId 集合 */
    public java.util.Set<Long> getOnlineUserIds()
    {
        return sessions.keySet();
    }
}
