package com.ruoyi.wspush.controller;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.core.domain.entity.SysUser;
import com.ruoyi.system.mapper.SysUserMapper;
import com.ruoyi.system.mapper.SysMessageMapper;
import com.ruoyi.system.domain.SysMessage;
import com.ruoyi.wspush.domain.SysChatMessage;
import com.ruoyi.wspush.domain.SysChatSession;
import com.ruoyi.wspush.mapper.SysChatMessageMapper;
import com.ruoyi.wspush.mapper.SysChatSessionMapper;
import com.ruoyi.wspush.service.WsSessionRegistry;
import com.ruoyi.common.constant.CacheConstants;
import com.ruoyi.common.core.domain.model.LoginUser;
import com.ruoyi.common.core.redis.RedisCache;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.*;
import java.util.stream.Collectors;

/**
 * 聊天 REST 接口（桌面端 HTTP 走这里，实时推送走 /ws/push）
 */
@RestController
@RequestMapping("/desktop/chat")
public class WsChatController extends BaseController
{
    private static final ObjectMapper MAPPER = new ObjectMapper();

    @Autowired
    private SysChatSessionMapper sessionMapper;

    @Autowired
    private SysChatMessageMapper messageMapper;

    @Autowired
    private WsSessionRegistry registry;

    @Autowired
    private RedisCache redisCache;

    @Autowired
    private SysUserMapper userMapper;

    @Autowired
    private SysMessageMapper sysMessageMapper;

    /** 当前登录用户的会话列表（含对方昵称 + 最新消息摘要 + 未读数） */
    @GetMapping("/sessions")
    public AjaxResult sessions()
    {
        Long userId = getUserId();
        List<SysChatSession> list = sessionMapper.listByUser(userId);
        AjaxResult r = AjaxResult.success(list);
        // 额外给个总未读数
        long totalUnread = list.stream().mapToLong(s ->
            s.getUser1Id().equals(userId)
                ? (s.getUser1Unread() == null ? 0 : s.getUser1Unread())
                : (s.getUser2Unread() == null ? 0 : s.getUser2Unread())
        ).sum();
        r.put("totalUnread", totalUnread);
        return r;
    }

    /**
     * 通讯录：返回所有可用的聊天对象（系统启用中的用户，排除自己）
     * 只暴露必要字段：userId / nickName / userName / avatar / deptName
     */
    @GetMapping("/contacts")
    public AjaxResult contacts()
    {
        Long me = getUserId();
        // 直接调 mapper，不走 startPage，拿全部
        List<SysUser> all = userMapper.selectUserList(new SysUser());
        List<Map<String, Object>> result = all.stream()
                .filter(u -> !u.getUserId().equals(me))
                .filter(u -> "0".equals(u.getStatus()))   // 启用中的
                .map(u -> {
                    Map<String, Object> m = new HashMap<>();
                    m.put("userId",   u.getUserId());
                    m.put("nickName", u.getNickName());
                    m.put("userName", u.getUserName());
                    m.put("avatar",   u.getAvatar());
                    m.put("deptName", u.getDept() != null ? u.getDept().getDeptName() : null);
                    return m;
                })
                .collect(Collectors.toList());
        return AjaxResult.success(result);
    }

    /**
     * 在线状态：基于 Redis 登录 token 判断（比 WS session 更准确）
     * 只要用户登录了(token 在 Redis 里没过期)就算在线,不管 WS 连没连上
     */
    @GetMapping("/online")
    public AjaxResult online()
    {
        Collection<String> keys = redisCache.keys(CacheConstants.LOGIN_TOKEN_KEY + "*");
        Set<Long> onlineIds = new HashSet<>();
        if (keys != null)
        {
            for (String key : keys)
            {
                try
                {
                    LoginUser lu = redisCache.getCacheObject(key);
                    if (lu != null && lu.getUserId() != null)
                    {
                        onlineIds.add(lu.getUserId());
                    }
                }
                catch (Exception ignored) {}
            }
        }
        return AjaxResult.success(new ArrayList<>(onlineIds));
    }

    /**
     * 与某一用户的历史消息（按时间升序）
     *
     * @param partnerId  对方 userId（必填）
     * @param sinceId    可选：只取 > 该 msgId 的新消息（客户端本地已缓存到某条）
     * @param limit      可选，默认 100
     */
    @GetMapping("/history")
    public AjaxResult history(@RequestParam Long partnerId,
                              @RequestParam(required = false) Long sinceId,
                              @RequestParam(defaultValue = "100") int limit)
    {
        Long me = getUserId();
        SysChatSession session = sessionMapper.findPair(me, partnerId);
        if (session == null)
        {
            return AjaxResult.success(List.of());
        }
        List<SysChatMessage> list = messageMapper.listBySession(session.getSessionId(), sinceId, limit);
        return AjaxResult.success(list);
    }

    /**
     * 发送消息
     */
    @PostMapping("/send")
    public AjaxResult send(@RequestBody Map<String, Object> body)
    {
        Long me = getUserId();
        Long toUser = ((Number) body.get("toUser")).longValue();
        String content = (String) body.get("content");
        if (toUser == null || StringUtils.isEmpty(content))
        {
            return AjaxResult.error("参数缺失");
        }
        if (me.equals(toUser))
        {
            return AjaxResult.error("不能和自己聊天");
        }
        // 找会话或创建
        SysChatSession session = sessionMapper.findPair(me, toUser);
        if (session == null)
        {
            session = new SysChatSession();
            session.setUser1Id(Math.min(me, toUser));
            session.setUser2Id(Math.max(me, toUser));
            sessionMapper.insert(session);
        }

        // 写消息
        SysChatMessage msg = new SysChatMessage();
        msg.setSessionId(session.getSessionId());
        msg.setFromUser(me);
        msg.setToUser(toUser);
        msg.setContent(content);
        // 允许前端指定 msgType: 1文本 2图片 3文件, 默认 1
        Object mt = body.get("msgType");
        msg.setMsgType(mt != null ? ((Number) mt).intValue() : 1);
        messageMapper.insert(msg);

        // 更新会话 last_msg + 对方未读数 +1
        session.setLastMsgId(msg.getMsgId());
        sessionMapper.updateLastMsg(session);
        String otherColumn = session.getUser1Id().equals(toUser) ? "user1" : "user2";
        sessionMapper.incrUnread(session.getSessionId(), otherColumn);

        // 实时 WS 推送（对端在线才会送达）
        if (registry.isOnline(toUser))
        {
            Map<String, Object> frame = new HashMap<>();
            frame.put("type", "CHAT");
            Map<String, Object> data = new HashMap<>();
            data.put("sessionId", session.getSessionId());
            data.put("msgId", msg.getMsgId());
            data.put("fromUser", me);
            data.put("content", content);
            data.put("msgType", msg.getMsgType());
            data.put("createTime", msg.getCreateTime());
            frame.put("data", data);
            frame.put("ts", System.currentTimeMillis());
            try
            {
                registry.sendToUser(toUser, MAPPER.writeValueAsString(frame));
            }
            catch (Exception ignore) {}
        }
        // 给发送方回推一条（用于本地多端同步）
        if (registry.isOnline(me))
        {
            Map<String, Object> frame = new HashMap<>();
            frame.put("type", "CHAT_SENT_ACK");
            frame.put("data", Map.of("msgId", msg.getMsgId()));
            frame.put("ts", System.currentTimeMillis());
            try
            {
                registry.sendToUser(me, MAPPER.writeValueAsString(frame));
            }
            catch (Exception ignore) {}
        }

        return AjaxResult.success(msg);
    }

    /**
     * 把某会话中发给我的消息标记为已读（只清自己那一侧的未读数）
     */
    @PostMapping("/markRead")
    public AjaxResult markRead(@RequestParam Long sessionId)
    {
        Long me = getUserId();
        messageMapper.markRead(sessionId, me);

        // 查 session 确认我是 user1 还是 user2,只清自己那一侧的未读数
        SysChatSession session = sessionMapper.selectById(sessionId);
        if (session != null) {
            String col = session.getUser1Id().equals(me) ? "user1" : "user2";
            sessionMapper.clearUnread(sessionId, col);
        }
        return AjaxResult.success();
    }

    // ================= 桌面端系统消息接口 =================

    /**
     * 桌面端:拉发给我的消息列表(含已读状态、含已读、含全局推送)
     * 前端 MessagePanel 用这个,不走 /system/message/list(需要 system:message:list 权限)
     */
    @GetMapping("/messages")
    public AjaxResult desktopMessages()
    {
        Long userId = getUserId();
        List<SysMessage> list = sysMessageMapper.selectDesktopMessages(userId);
        long unread = list.stream().filter(m -> !Boolean.TRUE.equals(m.getIsRead())).count();
        AjaxResult r = AjaxResult.success(list);
        r.put("totalUnread", unread);
        return r;
    }

    /**
     * 桌面端:标记一条消息已读
     */
    @PostMapping("/markMessageRead")
    public AjaxResult markMessageRead(@RequestParam Long messageId)
    {
        Long me = getUserId();
        sysMessageMapper.insertMessageRead(messageId, me);
        return AjaxResult.success();
    }

    /**
     * 桌面端:批量标记已读(逗号分隔 messageIds)
     */
    @PostMapping("/markMessageReadAll")
    public AjaxResult markMessageReadAll(@RequestParam String messageIds)
    {
        Long me = getUserId();
        if (StringUtils.isNotEmpty(messageIds)) {
            Long[] ids = java.util.Arrays.stream(messageIds.split(","))
                .map(String::trim).filter(s -> !s.isEmpty())
                .map(Long::parseLong).toArray(Long[]::new);
            sysMessageMapper.insertMessageReadBatch(me, ids);
        }
        return AjaxResult.success();
    }
}
