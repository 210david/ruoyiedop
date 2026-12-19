package com.ruoyi.wspush.mapper;

import com.ruoyi.wspush.domain.SysChatMessage;
import org.apache.ibatis.annotations.Param;

import java.util.List;

/**
 * 聊天消息 Mapper
 */
public interface SysChatMessageMapper
{
    int insert(SysChatMessage msg);

    /** 拉历史消息（按时间升序） */
    List<SysChatMessage> listBySession(@Param("sessionId") Long sessionId,
                                        @Param("sinceId") Long sinceId,
                                        @Param("limit") int limit);

    /** 把 toUser 的未读置为已读 */
    int markRead(@Param("sessionId") Long sessionId, @Param("toUser") Long toUser);
}
