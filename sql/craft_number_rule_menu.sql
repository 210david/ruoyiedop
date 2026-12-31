-- =====================================================================
-- 编码规则按模块分开管理（用户要求：每个模块的编码规则在对应模块内管理）
-- 工艺设计目录(20000)下新增「编码规则」菜单，复用 pdm/numberRule 页面，
-- 经 ?module=pdm_craft 过滤工艺设计专属规则（GY/GX/MB）；
-- 产品设计(11000)下原「编码规则」菜单保持 module=pdm 默认（不再显示工艺规则）。
-- 幂等可重复执行
-- =====================================================================

-- 一、工艺设计目录下新增编码规则菜单（20160 段）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20160, '编码规则', 20000, 5, 'numberRule', 'pdm/numberRule/index', '{"module":"pdm_craft"}', 'PdmCraftNumberRule', 1, 0, 'C', '0', '0', 'pdm:numberRule:list', 'number', 'admin', sysdate(), '工艺设计编码规则管理（GY/GX/MB）' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20160);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20161, '编码规则查询', 20160, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:numberRule:query', '#', 'admin', sysdate(), '工艺设计编码规则按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20161);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20162, '编码规则新增', 20160, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:numberRule:add', '#', 'admin', sysdate(), '工艺设计编码规则按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20162);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20163, '编码规则修改', 20160, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:numberRule:edit', '#', 'admin', sysdate(), '工艺设计编码规则按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20163);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20164, '编码规则删除', 20160, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:numberRule:remove', '#', 'admin', sysdate(), '工艺设计编码规则按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20164);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20165, '编码规则导出', 20160, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:numberRule:export', '#', 'admin', sysdate(), '工艺设计编码规则按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20165);

-- admin 授权（幂等）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id BETWEEN 20160 AND 20169
AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = 1 AND rm.menu_id = m.menu_id);

-- 角色授权（工艺工程师/工艺主管同步获得编码规则权限）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id FROM sys_role r CROSS JOIN sys_menu m
WHERE r.role_key IN ('craft_engineer','craft_director')
AND m.menu_id BETWEEN 20160 AND 20169
AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id);

-- 复核
SELECT menu_id, menu_name, parent_id, query FROM sys_menu WHERE menu_id BETWEEN 20160 AND 20169 ORDER BY menu_id;
