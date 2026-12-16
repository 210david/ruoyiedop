-- ============================================================
-- 桌面端聊天功能初始化脚本
-- 执行库: ruoyi_ylsp
-- 创建日期: 2026-11-26
-- ============================================================

-- 一对一聊天会话
CREATE TABLE IF NOT EXISTS sys_chat_session (
  session_id     BIGINT       NOT NULL AUTO_INCREMENT COMMENT '会话ID',
  user1_id       BIGINT       NOT NULL COMMENT '用户1ID (小ID)',
  user2_id       BIGINT       NOT NULL COMMENT '用户2ID (大ID)',
  last_msg_id    BIGINT                COMMENT '最后一条消息ID',
  last_msg_time  DATETIME              COMMENT '最后一条消息时间',
  user1_unread   INT          DEFAULT 0 COMMENT '用户1未读数',
  user2_unread   INT          DEFAULT 0 COMMENT '用户2未读数',
  create_time    DATETIME     DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  update_time    DATETIME     ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (session_id),
  UNIQUE KEY uk_pair (user1_id, user2_id),
  KEY idx_user1 (user1_id),
  KEY idx_user2 (user2_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='一对一聊天会话';

-- 聊天消息
CREATE TABLE IF NOT EXISTS sys_chat_message (
  msg_id         BIGINT       NOT NULL AUTO_INCREMENT COMMENT '消息ID',
  session_id     BIGINT       NOT NULL COMMENT '会话ID',
  from_user      BIGINT       NOT NULL COMMENT '发送方ID',
  to_user        BIGINT       NOT NULL COMMENT '接收方ID',
  content        TEXT                  COMMENT '消息内容',
  msg_type       TINYINT      DEFAULT 1 COMMENT '1文本 2图片 3文件',
  is_read        TINYINT      DEFAULT 0 COMMENT '接收方是否已读 0未读 1已读',
  create_time    DATETIME     DEFAULT CURRENT_TIMESTAMP COMMENT '发送时间',
  PRIMARY KEY (msg_id),
  KEY idx_session_time (session_id, msg_id),
  KEY idx_from_user (from_user),
  KEY idx_to_user_read (to_user, is_read)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='聊天消息';
