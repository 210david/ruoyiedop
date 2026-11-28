-- ============================================================
-- 数据回收站功能
-- 位置：系统管理 > 系统设置 > 数据回收站
-- 说明：汇总各业务模块软删除（del_flag='2'）的数据，管理员可恢复或彻底删除。
--       可操作的表由后端 RecycleBinRegistry 白名单静态注册（pms/mms/qms/wms/hr/fin/oa 共 129 张）。
-- 幂等：可重复执行。
-- ============================================================

-- 1. 新增菜单：系统设置 > 数据回收站（父级为「系统设置」目录 90649064）
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '数据回收站', 90649064, 10, 'recycleBin', 'system/recycleBin/index', NULL, NULL, 1, 0, 'C', '0', '0', 'system:recycleBin:list', 'recycle', 'admin', NOW(), '汇总软删除业务数据，支持恢复与彻底删除'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE parent_id = 90649064 AND menu_name = '数据回收站');

SET @recycle_menu = (SELECT menu_id FROM sys_menu WHERE parent_id = 90649064 AND menu_name = '数据回收站' LIMIT 1);

-- 2. 按钮：查询详情 / 恢复 / 彻底删除
INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '回收站数据详情', @recycle_menu, 1, 'F', '0', '0', 'system:recycleBin:query', '#', 'admin', NOW(), '查看回收站记录详情'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE parent_id = @recycle_menu AND perms = 'system:recycleBin:query');

INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '回收站数据恢复', @recycle_menu, 2, 'F', '0', '0', 'system:recycleBin:restore', '#', 'admin', NOW(), '恢复软删除数据'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE parent_id = @recycle_menu AND perms = 'system:recycleBin:restore');

INSERT INTO sys_menu (menu_name, parent_id, order_num, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '回收站数据彻底删除', @recycle_menu, 3, 'F', '0', '0', 'system:recycleBin:purge', '#', 'admin', NOW(), '物理删除回收站数据（不可恢复）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE parent_id = @recycle_menu AND perms = 'system:recycleBin:purge');

-- 3. 授权给已拥有「系统设置」目录的角色
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON m.menu_id IN (
    @recycle_menu,
    (SELECT menu_id FROM sys_menu WHERE parent_id = @recycle_menu AND perms = 'system:recycleBin:query' LIMIT 1),
    (SELECT menu_id FROM sys_menu WHERE parent_id = @recycle_menu AND perms = 'system:recycleBin:restore' LIMIT 1),
    (SELECT menu_id FROM sys_menu WHERE parent_id = @recycle_menu AND perms = 'system:recycleBin:purge' LIMIT 1)
)
WHERE rm.menu_id = 90649064
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);
