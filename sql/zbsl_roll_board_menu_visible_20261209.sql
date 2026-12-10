-- =====================================================================
-- 工位大屏改为独立菜单页面（2026-12-09）
-- 背景：工位大屏原为隐藏菜单（visible='1'），仅通过卷明细管理页按钮跳转；
--       现调整为独立菜单入口，卷明细页不再保留跳转按钮。
-- 说明：RuoYi 中 sys_menu.visible：'0'显示 / '1'隐藏
-- 执行后需重新登录或刷新页面使菜单生效。
-- =====================================================================

-- 1) 将已有「工位大屏」菜单改为显示
UPDATE sys_menu
SET visible = '0', update_by = 'admin', update_time = NOW()
WHERE perms = 'mms:roll:board' AND visible = '1';

-- 2) 若现场库尚未创建工位大屏菜单，补插一条显示状态的菜单（挂生产管理目录下）
SET @parentId = (SELECT menu_id FROM sys_menu WHERE menu_name = '生产管理' AND parent_id = 0 LIMIT 1);
SET @parentId = IFNULL(@parentId, 0);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '工位大屏', @parentId, 21, 'rollBoard', 'mms/roll/board', 1, 0, 'C', '0', '0', 'mms:roll:board', 'monitor', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM (SELECT menu_id FROM sys_menu WHERE perms = 'mms:roll:board') t);

-- 3) 为非超管角色补授 mms:roll:board 权限时，请通过 系统管理-角色管理 勾选该菜单后保存
