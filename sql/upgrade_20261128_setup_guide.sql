-- ============================================================
-- 系统启用引导（双模式 + 后台开关）
-- 1. 管理员模式：欢迎 → 企业信息 → 组织架构 → 管理员安全 → 模块启用/引导设置
-- 2. 普通用户模式：欢迎 → 平台导览 → 账号安全 → 开始使用
-- 3. 后台开关：管理员可在向导内开启/关闭自动引导，可重置全员引导
-- 幂等：重复执行不会产生重复数据
-- ============================================================

-- 1. 用户引导完成记录表
CREATE TABLE IF NOT EXISTS sys_user_guide_done (
  user_id    bigint       NOT NULL COMMENT '用户ID',
  done_time  datetime     DEFAULT NULL COMMENT '完成时间',
  PRIMARY KEY (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户引导完成记录';

-- 2. 引导总开关（true=启用自动引导，false=关闭；键不存在时初始化为 true）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '系统启用引导开关', 'sys.setup.guide.enabled', 'true', 'Y', 'admin', NOW(), '自动引导总开关：true=启用 false=关闭（对管理员和普通用户同时生效）'
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'sys.setup.guide.enabled');

-- 3. 管理员引导完成标记初始值（未完成）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '系统启用引导完成标记', 'sys.setup.guide.done', 'false', 'Y', 'admin', NOW(), '管理员系统引导完成标记：true=已完成'
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'sys.setup.guide.done');

-- 4. 菜单（系统设置下；兼容「系统设置」目录，找不到时回退「系统管理」）
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '系统启用引导',
       COALESCE(
         (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE menu_name = '系统设置' AND menu_type = 'M' AND status = '0' LIMIT 1) t),
         (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE menu_name = '系统管理' AND parent_id = 0 LIMIT 1) t)
       ), 8,
       'setupGuide', 'system/setupGuide/index', '', '', 1, 0, 'C', '0', '0', 'system:setupGuide:query', 'checkbox',
       'admin', NOW(), '系统启用向导：管理员配置/普通用户使用引导，含开关与重置'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'system:setupGuide:query');

-- 4.1 已有部署的旧位置菜单迁移到「系统设置」下
UPDATE sys_menu m
SET m.parent_id = COALESCE(
      (SELECT t.menu_id FROM (SELECT menu_id FROM sys_menu WHERE menu_name = '系统设置' AND menu_type = 'M' AND status = '0' LIMIT 1) t),
      m.parent_id),
    m.order_num = 8
WHERE m.perms = 'system:setupGuide:query';

-- 5. 按钮权限
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '引导完成标记', (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE perms = 'system:setupGuide:query' LIMIT 1) t), 1,
       '', '', '', '', 1, 0, 'F', '0', '0', 'system:setupGuide:complete', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'system:setupGuide:complete');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '引导设置', (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE perms = 'system:setupGuide:query' LIMIT 1) t), 2,
       '', '', '', '', 1, 0, 'F', '0', '0', 'system:setupGuide:setting', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'system:setupGuide:setting');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '引导重置', (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE perms = 'system:setupGuide:query' LIMIT 1) t), 3,
       '', '', '', '', 1, 0, 'F', '0', '0', 'system:setupGuide:reset', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'system:setupGuide:reset');
