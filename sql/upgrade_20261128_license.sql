-- ============================================================
-- 系统授权（License）功能：信息展示 + 授权文件导入（仅展示不硬控）
-- 位置：系统管理 > 系统设置 > 系统授权
-- 说明：授权数据存于 sys_config；生成授权文件使用厂商侧离线工具 scripts/license_gen.py
-- 幂等：重复执行不会产生重复数据
-- ============================================================

-- 1. 授权数据参数位（空值=未授权；导入授权后由后端写入完整 JSON）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '系统授权数据', 'system.license.data', '', 'Y', 'admin', NOW(), '系统授权License JSON（含签名），由授权文件导入接口写入，请勿手工修改'
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'system.license.data');

-- 2. 新增菜单：系统设置 > 系统授权（父级为「系统设置」目录 90649064）
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '系统授权', 90649064, 9, 'license', 'system/license/index', '', '', 1, 0, 'C', '0', '0', 'system:license:query', 'validCode', 'admin', NOW(), '系统授权信息与License导入（仅展示不硬控）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'system:license:query');

-- 3. 导入按钮权限
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '授权导入', (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE perms = 'system:license:query' LIMIT 1) t), 1,
       '', '', '', '', 1, 0, 'F', '0', '0', 'system:license:import', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'system:license:import');

-- 4. 授权给已拥有「系统设置」目录的角色
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON m.menu_id IN (
    (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE perms = 'system:license:query' LIMIT 1) t),
    (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE perms = 'system:license:import' LIMIT 1) t)
)
WHERE rm.menu_id = 90649064
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);
