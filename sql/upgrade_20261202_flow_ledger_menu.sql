-- ============================================================
-- 20261202 流程台账菜单结构调整（同步 yhny 分支方案）
-- 变更：流程台账由单页（左列表+右数据）调整为目录菜单，
--       每个台账独立子菜单，portal.vue 携带 query={"ledgerId":N}
--       进入单台账模式（隐藏左侧台账列表，直接展示该台账数据）
-- 幂等：可安全重复执行
-- ============================================================

-- 1. 流程台账改为目录菜单
UPDATE sys_menu
SET menu_type = 'M', component = NULL, perms = ''
WHERE menu_id = 9064600;

-- 2. 台账子菜单（一个台账一个菜单）
DELETE FROM sys_role_menu WHERE menu_id IN (9064616, 9064617);
DELETE FROM sys_menu WHERE menu_id IN (9064616, 9064617);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES (9064616, '用印流程台账', 9064600, 0, 'l1', 'flowable/ledger/portal', '{"ledgerId":7}', 1, 0, 'C', '0', '0', 'flowable:ledger:view', 'table', 'admin', sysdate(), '流程台账-用印流程台账菜单'),
       (9064617, '请假流程', 9064600, 1, 'l2', 'flowable/ledger/portal', '{"ledgerId":16}', 1, 0, 'C', '0', '0', 'flowable:ledger:view', 'table', 'admin', sysdate(), '流程台账-请假流程菜单');

-- 3. 角色授权（与 yhny 保持一致：仅超级管理员显式授权，其他角色按需在角色管理中配置）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m WHERE m.menu_id IN (9064616, 9064617)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = 1 AND rm.menu_id = m.menu_id);
