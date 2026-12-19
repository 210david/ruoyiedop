package com.ruoyi.wspush.mapper;

import com.ruoyi.wspush.domain.SysChatSession;
import org.apache.ibatis.annotations.Param;

import java.util.List;

/**
 * 聊天会话 Mapper
 */
public interface SysChatSessionMapper
{
    /** 按 sessionId 查询 */
    SysChatSession selectById(Long sessionId);

    /** 找一条和对方的会话（不存在返回 null） */
    SysChatSession findPair(@Param("u1") Long u1, @Param("u2") Long u2);

    /** 列出与该用户有关的所有会话（含对方用户名/最新消息） */
    List<SysChatSession> listByUser(Long userId);

    /** 插入新会话 */
    int insert(SysChatSession s);

    /** 更新最后一条消息 ID/时间/内容 */
    int updateLastMsg(SysChatSession s);

    /** 清空某一方未读数 */
    int clearUnread(@Param("sessionId") Long sessionId, @Param("userColumn") String userColumn);

    /** 给某一方未读数 +1 */
    int incrUnread(@Param("sessionId") Long sessionId, @Param("userColumn") String userColumn);
}
