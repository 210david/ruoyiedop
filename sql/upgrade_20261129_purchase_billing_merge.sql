-- =====================================================================
-- 升级脚本：进货开单合并进采购订单管理（2026-11-29）
-- 目标库：RUOYI_DWX
-- 前置：无
-- 幂等：是（可重复执行）
-- 内容：
--   1. 删除「进货开单」菜单（907133）及角色关联
--   2. 采购订单管理新增「冲红」按钮权限（pms:order:red）
--   3. 清理进货开单编号规则 pms_purchase_billing
-- 来源清单：
--   - 采购订单审批通过写入供应商应付往来（mk_supplier_ap，原进货开单逻辑合并）
--   - 采购订单冲红（红字反冲镜像负数入库单 + 库存回退 + 应付冲减）
--   - 经营流水新增采购订单/采购冲红单据
--   - 打印中心进货单查询改为查采购订单（/mk/tradeBilling/purchase/detail）
-- =====================================================================

-- 1. 删除「进货开单」菜单及角色关联
DELETE FROM sys_role_menu WHERE menu_id = 907133;
DELETE FROM sys_menu WHERE menu_id = 907133 AND menu_name = '进货开单';

-- 2. 采购订单管理新增「冲红」按钮权限（pms:order:red，挂在采购订单 4434 下；menu_id 9064631 避开换货按钮 907135）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064631, '采购订单冲红', 4434, 7, '', NULL, 1, 0, 'F', '0', '0', 'pms:order:red', '#', 'admin', NOW(), '采购订单冲红（红字反冲）按钮'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064631 OR (parent_id = 4434 AND perms = 'pms:order:red'));

-- 3. 清理进货开单编号规则（模块已下线）
DELETE FROM mk_number_rule WHERE rule_code = 'pms_purchase_billing';

-- =====================================================================
-- 自检段（只读）
-- =====================================================================
-- 自检1：进货开单菜单应不存在
SELECT 'MENU_PURCHASE_BILLING_REMOVED' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907133;

-- 自检2：冲红按钮权限应存在
SELECT 'PMS_ORDER_RED_PERM_EXISTS' AS check_item,
       CASE WHEN COUNT(*) >= 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 9064631 AND perms = 'pms:order:red';

-- 自检3：进货开单编号规则应不存在
SELECT 'NUMBER_RULE_PMS_PURCHASE_REMOVED' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code = 'pms_purchase_billing';

-- 自检4：mk_purchase_billing 应无业务数据（合并前提）
SELECT 'NO_PURCHASE_BILLING_DATA' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL（存在历史进货单数据，请人工核对）' END AS check_result
FROM mk_purchase_billing;
