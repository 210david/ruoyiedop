-- =============================================================================
-- 2026-12-30 验收问题修复 SQL（幂等，可重复执行）
-- 执行：mysql -uroot -p <库名> < sql/fix_20261230_uat_issues.sql
-- 执行后：刷新页面即可；涉及 sys_config 的改动会即时生效（RuoYi 参数有缓存时重启后端）。
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 问题 2：普通用户「新手上路」点击业务全景图等任务提示 404 —— 暂时全部下线
--
-- 说明：
--   前端已直接移除工作台「新手上路」卡片与「常用功能 → 自定义」里的引导开关。
--   下面这条 SQL 是数据库侧兜底：把系统级开关 sys.onboard.enabled 置为 false，
--   后端 /home/onboard 会返回 globalEnabled=false，即使有人访问旧版前端也看不到引导。
--   后续恢复时把 config_value 改回 'true' 即可，任务模板数据（sys_role_onboard_task）不动。
-- ---------------------------------------------------------------------------
UPDATE sys_config
   SET config_value = 'false',
       update_by    = 'admin',
       update_time  = NOW(),
       remark       = '2026-12-30 验收问题暂时下线新手上路；恢复时改回 true'
 WHERE config_key = 'sys.onboard.enabled';

-- 兜底：如果该参数不存在（新环境未执行过 home_shortcut_onboard.sql），插入一条 false
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '新手上路-全局开关', 'sys.onboard.enabled', 'false', 'Y', 'admin', NOW(),
       '2026-12-30 验收问题暂时下线新手上路；恢复时改回 true'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'sys.onboard.enabled');

-- ---------------------------------------------------------------------------
-- 校验：应返回一行且 config_value = 'false'
-- ---------------------------------------------------------------------------
SELECT config_key, config_value, update_time FROM sys_config WHERE config_key = 'sys.onboard.enabled';
