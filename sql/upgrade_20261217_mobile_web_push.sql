-- =============================================================
-- 移动端 Web Push 推送订阅表 sys_push_subscription（2026-12-17）
-- 用途：移动端 H5(PWA) 订阅浏览器推送后登记端点，后端消息落库时
--       通过 Web Push(VAPID) 推送到未打开的浏览器/添加到主屏的 PWA
-- 设计：每台设备（endpoint）一行，同一用户可多设备；收到 404/410 时后端删除
-- 依赖：表 sys_message（消息源）、sys_config（VAPID 密钥）
-- 幂等：CREATE TABLE IF NOT EXISTS + 唯一键，重复执行不产生脏数据
-- 适用：已有数据的客户库增量升级
-- =============================================================

CREATE TABLE IF NOT EXISTS `sys_push_subscription` (
  `id`            BIGINT(20)   NOT NULL AUTO_INCREMENT COMMENT '主键',
  `user_id`       BIGINT(20)   NOT NULL                COMMENT '用户ID',
  `endpoint`      VARCHAR(500) NOT NULL                COMMENT '推送端点URL（push service 分配，设备唯一）',
  `p256dh`        VARCHAR(200) NOT NULL                COMMENT '客户端公钥（Base64URL，订阅.keys.p256dh）',
  `auth`          VARCHAR(100) NOT NULL                COMMENT '认证密钥（Base64URL，订阅.keys.auth）',
  `user_agent`    VARCHAR(300) DEFAULT NULL            COMMENT '订阅时的 UA（排查设备用）',
  `status`        CHAR(1)      DEFAULT '1'             COMMENT '状态（1启用 0已失效）',
  `create_time`   DATETIME     DEFAULT NULL            COMMENT '订阅时间',
  `last_push_time` DATETIME    DEFAULT NULL            COMMENT '最近一次推送时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_endpoint` (`endpoint`),
  KEY `idx_user_id` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='移动端Web Push订阅表（每设备一行）';

-- =============================================================
-- Web Push VAPID 服务器密钥对（sys_config，部署方按需替换）
-- 注意：这里写入的是一对可用的示例密钥（公开仓库内不安全），
--       生产环境务必用 npx web-push generate-vapid-keys 重新生成并更新，
--       更换密钥后旧订阅在下次推送时自动清理，用户重新进入页面即可重新订阅。
-- =============================================================
INSERT INTO `sys_config`
    (`config_name`, `config_key`, `config_value`, `config_type`, `remark`, `create_by`, `create_time`)
SELECT '移动端Web Push VAPID公钥', 'app.mobile.push.vapid.public', 'BMSYCoRzawyvkRsRZaNGo7yHa6_HADFSOhHwLRijtIxGBkek5bi8oDqxpfktZna2lwQiDfv5VkYJJxSUM5T9UZ4', 'Y',
       'VAPID 应用服务器公钥（Base64URL 65字节）；更换后旧订阅自动失效，需重新订阅', 'admin', sysdate()
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_config` WHERE `config_key` = 'app.mobile.push.vapid.public'
);

INSERT INTO `sys_config`
    (`config_name`, `config_key`, `config_value`, `config_type`, `remark`, `create_by`, `create_time`)
SELECT '移动端Web Push VAPID私钥', 'app.mobile.push.vapid.private', 'Ty8SYoqxxEnoRGHTLI3njVjPP8fZfUWqeN_o7f_w-BA', 'Y',
       'VAPID 应用服务器私钥（Base64URL 32字节），泄露即任何人可冒名推送，务必保密', 'admin', sysdate()
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_config` WHERE `config_key` = 'app.mobile.push.vapid.private'
);

-- 移动端推送总开关（Y启用；N=完全关闭推送，不出订阅入口也不发推送）
INSERT INTO `sys_config`
    (`config_name`, `config_key`, `config_value`, `config_type`, `remark`, `create_by`, `create_time`)
SELECT '移动端Web Push开关', 'app.mobile.push.enabled', 'Y', 'Y',
       'Y=启用Web Push；N=停用（订阅接口返回关闭提示，后端不再推送）', 'admin', sysdate()
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_config` WHERE `config_key` = 'app.mobile.push.enabled'
);

-- 校验查询
-- SELECT config_key, config_value FROM sys_config
--  WHERE config_key LIKE 'app.mobile.push.%';
-- SELECT COUNT(*) FROM sys_push_subscription;

-- 回退语句
-- DELETE FROM sys_config WHERE config_key IN ('app.mobile.push.vapid.public','app.mobile.push.vapid.private','app.mobile.push.enabled');
-- DROP TABLE IF EXISTS sys_push_subscription;
