-- ============================================================
-- 销售管理菜单扩展：销售换货 / 团队管理 / 售后管理 + 数据分析改名统计分析
-- ============================================================

-- 0. 数据分析 → 统计分析
UPDATE sys_menu SET menu_name = '统计分析' WHERE menu_id = 4006 AND menu_name = '数据分析';

-- 1. 销售换货：挂在「销售订单执行」(4487) 下，「订单退货」(4158) 之后
--    订单退货 order_num=1 → 换货取 1.5 语义，用 2 并将后续菜单顺延
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '销售换货', 4487, 2, 'exchange', 'mk/exchange/index', NULL, NULL, 1, 0, 'C', '0', '0', 'marketing:exchange:list', 'swap', 'admin', NOW(), '销售换货管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name='销售换货' AND parent_id=4487);
SET @exchange_menu = (SELECT menu_id FROM sys_menu WHERE menu_name='销售换货' AND parent_id=4487 LIMIT 1);
-- 顺延「销售订单执行」下原有 order_num>=2 的菜单
UPDATE sys_menu SET order_num = order_num + 1 WHERE parent_id = 4487 AND order_num >= 2 AND menu_id <> @exchange_menu;

INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '换货查询', @exchange_menu, 1, 'F', '0', '0', 'marketing:exchange:query', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:exchange:query' AND parent_id=@exchange_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '换货新增', @exchange_menu, 2, 'F', '0', '0', 'marketing:exchange:add', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:exchange:add' AND parent_id=@exchange_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '换货修改', @exchange_menu, 3, 'F', '0', '0', 'marketing:exchange:edit', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:exchange:edit' AND parent_id=@exchange_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '换货删除', @exchange_menu, 4, 'F', '0', '0', 'marketing:exchange:remove', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:exchange:remove' AND parent_id=@exchange_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '换货导出', @exchange_menu, 5, 'F', '0', '0', 'marketing:exchange:export', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:exchange:export' AND parent_id=@exchange_menu);

-- 2. 团队管理：挂在销售管理(4000)下，「销售订单执行」(order_num=7) 之后 → order_num=8
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '团队管理', 4000, 8, 'team', 'mk/team/index', NULL, NULL, 1, 0, 'C', '0', '0', 'marketing:team:list', 'peoples', 'admin', NOW(), '销售团队管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name='团队管理' AND parent_id=4000);
SET @team_menu = (SELECT menu_id FROM sys_menu WHERE menu_name='团队管理' AND parent_id=4000 LIMIT 1);
-- 顺延原有 order_num>=8 的菜单
UPDATE sys_menu SET order_num = order_num + 1 WHERE parent_id = 4000 AND order_num >= 8 AND menu_id <> @team_menu;

INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '团队查询', @team_menu, 1, 'F', '0', '0', 'marketing:team:query', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:team:query' AND parent_id=@team_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '团队新增', @team_menu, 2, 'F', '0', '0', 'marketing:team:add', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:team:add' AND parent_id=@team_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '团队修改', @team_menu, 3, 'F', '0', '0', 'marketing:team:edit', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:team:edit' AND parent_id=@team_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '团队删除', @team_menu, 4, 'F', '0', '0', 'marketing:team:remove', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:team:remove' AND parent_id=@team_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '团队导出', @team_menu, 5, 'F', '0', '0', 'marketing:team:export', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:team:export' AND parent_id=@team_menu);

-- 3. 售后管理：挂在销售管理(4000)下，团队管理之后 → order_num=9
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '售后管理', 4000, 9, 'aftersale', 'mk/aftersale/index', NULL, NULL, 1, 0, 'C', '0', '0', 'marketing:aftersale:list', 'service', 'admin', NOW(), '售后管理（参照客诉管理）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name='售后管理' AND parent_id=4000);
SET @aftersale_menu = (SELECT menu_id FROM sys_menu WHERE menu_name='售后管理' AND parent_id=4000 LIMIT 1);
-- 顺延原有 order_num>=9 的菜单
UPDATE sys_menu SET order_num = order_num + 1 WHERE parent_id = 4000 AND order_num >= 9 AND menu_id <> @aftersale_menu;

INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '售后查询', @aftersale_menu, 1, 'F', '0', '0', 'marketing:aftersale:query', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:aftersale:query' AND parent_id=@aftersale_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '售后新增', @aftersale_menu, 2, 'F', '0', '0', 'marketing:aftersale:add', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:aftersale:add' AND parent_id=@aftersale_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '售后修改', @aftersale_menu, 3, 'F', '0', '0', 'marketing:aftersale:edit', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:aftersale:edit' AND parent_id=@aftersale_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '售后删除', @aftersale_menu, 4, 'F', '0', '0', 'marketing:aftersale:remove', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:aftersale:remove' AND parent_id=@aftersale_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '售后导出', @aftersale_menu, 5, 'F', '0', '0', 'marketing:aftersale:export', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:aftersale:export' AND parent_id=@aftersale_menu);
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '售后关闭', @aftersale_menu, 6, 'F', '0', '0', 'marketing:aftersale:close', '#', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='marketing:aftersale:close' AND parent_id=@aftersale_menu);

-- 4. 授权：拥有营销管理目录(4000)的角色 → 新增的三个页面菜单及其按钮
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON (m.menu_id IN (@exchange_menu, @team_menu, @aftersale_menu) OR m.parent_id IN (@exchange_menu, @team_menu, @aftersale_menu))
WHERE rm.menu_id = 4000
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);

-- 销售换货还需要拥有「销售订单执行」目录权限的角色可见
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON (m.menu_id = @exchange_menu OR m.parent_id = @exchange_menu)
WHERE rm.menu_id = 4487
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);
