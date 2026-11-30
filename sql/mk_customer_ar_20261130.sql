-- =============================================================
-- 营销管理 - 收款流水统计（客户应收汇总）菜单及权限
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 功能：按客户统计 累计应收 / 累计已收 / 当前剩余应收，支持应收明细、
--       收款流水下钻与导出；数据来源 mk_payment_plan / mk_payment_record
-- 特性：幂等（重复执行不产生重复菜单/授权）
-- =============================================================

-- ----------------------------
-- 0. 自检环境（目标库为滇味鲜 DWX）
-- ----------------------------
SELECT COUNT(*) AS check_dwx FROM sys_menu WHERE menu_id = 4000 AND menu_name = '营销管理';

-- ----------------------------
-- 1. 菜单：营销管理 → 销售订单执行 → 收款流水统计
-- ----------------------------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907310, '收款流水统计', 4487, 7, 'customerAr', 'mk/customerAr/index', 1, 0, 'C', '0', '0', 'mk:customerAr:list', 'money', 'admin', NOW(), '按客户统计累计应收/累计已收/当前剩余应收'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907310);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907311, '收款流水导出', 907310, 1, '#', '', 1, 0, 'F', '0', '0', 'mk:customerAr:export', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907311);

-- 修正重复执行后的名称/次序
UPDATE sys_menu SET menu_name = '收款流水统计', parent_id = 4487, order_num = 7, path = 'customerAr',
       component = 'mk/customerAr/index', perms = 'mk:customerAr:list', visible = '0', status = '0'
WHERE menu_id = 907310;
UPDATE sys_menu SET menu_name = '收款流水导出', parent_id = 907310, perms = 'mk:customerAr:export', visible = '0', status = '0'
WHERE menu_id = 907311;

-- ----------------------------
-- 2. 授权：与「收款管理(4110)」已有授权角色保持一致
-- ----------------------------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON m.menu_id IN (907310, 907311)
WHERE rm.menu_id = 4110
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);

-- ----------------------------
-- 3. 自检（执行后人工核对）
-- ----------------------------
-- 3.1 收款流水统计应挂在 销售订单执行(4487) 下，次序 7
SELECT menu_id, menu_name, parent_id, order_num, path, component, perms
FROM sys_menu WHERE menu_id IN (907310, 907311) ORDER BY menu_id;

-- 3.2 授权角色数应与收款管理(4110)一致
SELECT
  (SELECT COUNT(DISTINCT role_id) FROM sys_role_menu WHERE menu_id = 907310) AS stat_roles,
  (SELECT COUNT(DISTINCT role_id) FROM sys_role_menu WHERE menu_id = 4110) AS payment_roles;
