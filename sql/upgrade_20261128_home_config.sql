-- ============================================================
-- 首页配置功能：系统名称 / 系统Logo 管理员可配置
-- 位置：系统管理 > 系统设置 > 首页配置
-- 说明：配置值存于 sys_config 参数表，前端动态应用，无需改代码
-- ============================================================

-- 1. 初始化两个系统参数（存在则跳过）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '首页配置-系统名称', 'sys.home.systemName', '云淀淀粉数字化运营平台', 'Y', 'admin', NOW(), '侧边栏标题及浏览器标签页名称'
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'sys.home.systemName');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '首页配置-系统Logo', 'sys.home.logo', '', 'Y', 'admin', NOW(), '侧边栏Logo图片URL，留空使用默认Logo'
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'sys.home.logo');

-- 2. 新增菜单：系统设置 > 首页配置（父级为「系统设置」目录）
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES ('首页配置', 90649064, 8, 'homeConfig', 'system/homeConfig/index', NULL, NULL, 1, 0, 'C', '0', '0', 'system:config:query', 'color', 'admin', NOW(), '系统名称与Logo配置');

SET @home_config_menu = LAST_INSERT_ID();

-- 3. 保存按钮权限（perms 与后端参数修改接口一致，避免权限错位）
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES ('首页配置保存', @home_config_menu, 1, 'F', '0', '0', 'system:config:edit', '#', 'admin', NOW(), '保存系统名称/Logo配置');

SET @home_config_btn = LAST_INSERT_ID();

-- 4. 授权给已拥有「系统设置」目录的角色
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON m.menu_id IN (@home_config_menu, @home_config_btn)
WHERE rm.menu_id = 90649064
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);
