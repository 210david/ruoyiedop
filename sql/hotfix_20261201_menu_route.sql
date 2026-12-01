-- ============================================================
-- EDOP CFSP hotfix  2026-12-01
-- 菜单白板问题修复（同级同路径导致路由被空目录抢占）
--
-- 原因：历史遗留的隐藏空目录（type=M、无子菜单）与页面菜单
--       （type=C）挂在同一父级且 path 相同，生成完全相同的
--       前端路由。Vue Router 优先命中排在前面的空目录路由
--       （无组件），因此点击菜单后主内容区白板。
--
-- 处理：删除两个空目录及其角色授权记录，页面菜单不受影响。
--   4427 合同和订单管理 (parent 4197) 与 4428 采购合同管理 冲突
--   4005 合同订单       (parent 4000) 与 4090 销售合同管理 冲突
--
-- 幂等：重复执行无副作用。
-- ============================================================

DELETE FROM sys_role_menu WHERE menu_id IN (4427, 4005);
DELETE FROM sys_menu
 WHERE menu_id IN (4427, 4005)
   AND menu_type = 'M'
   AND NOT EXISTS (SELECT 1 FROM (SELECT parent_id FROM sys_menu WHERE parent_id IN (4427, 4005)) t);
