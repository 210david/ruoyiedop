-- =====================================================================
-- 升级脚本：采购管理新增「经营流水」菜单（2026-11-30）
-- 目标库：RUOYI_DWX
-- 前置：无
-- 幂等：是（可重复执行）
-- 内容：
--   1. 采购订单执行(4441) 下新增「经营流水」菜单（pms/billFlow/index，权限 pms:billFlow:list）
--   2. 授权给已拥有「采购订单执行」目录的角色
--   说明：经营流水查询已按 scope 拆分，营销管理仅显示销售业务，采购管理仅显示采购订单/采购冲红
-- =====================================================================

-- 1. 新增采购管理-经营流水菜单
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907161, '经营流水', 4441, 7, 'billFlow', 'pms/billFlow/index', 1, 0, 'C', '0', '0', 'pms:billFlow:list', 'chart', 'admin', NOW(), '采购经营流水（采购订单/采购冲红）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907161 OR (parent_id = 4441 AND path = 'billFlow'));

-- 2. 授权：与「采购订单执行」目录现有授权角色保持一致
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, 907161
FROM sys_role_menu rm
WHERE rm.menu_id = 4441
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = 907161);

-- =====================================================================
-- 自检段（只读）
-- =====================================================================
SELECT 'PMS_BILL_FLOW_MENU_EXISTS' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907161 AND perms = 'pms:billFlow:list';

SELECT 'PMS_BILL_FLOW_ROLE_GRANTED' AS check_item,
       CASE WHEN COUNT(*) >= 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_role_menu WHERE menu_id = 907161;

SELECT menu_id, menu_name, order_num, path, component, perms FROM sys_menu WHERE parent_id = 4441 ORDER BY order_num;
