-- ============================================================
-- 菜单：营销（销售）管理 > 项目管理
-- ============================================================

-- 1. 页面菜单（挂在营销管理目录 4000 下）
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '项目管理', 4000, 10, 'mk-project', 'mk/project/index', NULL, NULL, 1, 0, 'C', '0', '0', 'marketing:project:list', 'clipboard', 'admin', NOW(), '销售项目管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name = '项目管理' AND parent_id = 4000);

SET @mk_project_menu = (SELECT menu_id FROM sys_menu WHERE menu_name = '项目管理' AND parent_id = 4000 LIMIT 1);

-- 2. 按钮权限
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '项目查询', @mk_project_menu, 1, 'F', '0', '0', 'marketing:project:query', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'marketing:project:query' AND parent_id = @mk_project_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '项目新增', @mk_project_menu, 2, 'F', '0', '0', 'marketing:project:add', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'marketing:project:add' AND parent_id = @mk_project_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '项目修改', @mk_project_menu, 3, 'F', '0', '0', 'marketing:project:edit', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'marketing:project:edit' AND parent_id = @mk_project_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '项目删除', @mk_project_menu, 4, 'F', '0', '0', 'marketing:project:remove', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'marketing:project:remove' AND parent_id = @mk_project_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '项目导出', @mk_project_menu, 5, 'F', '0', '0', 'marketing:project:export', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'marketing:project:export' AND parent_id = @mk_project_menu);

-- 3. 授权给拥有营销管理目录的角色（与其他营销菜单保持一致）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON m.parent_id = @mk_project_menu
WHERE rm.menu_id = 4000
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, @mk_project_menu
FROM sys_role_menu rm
WHERE rm.menu_id = 4000
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = @mk_project_menu);
