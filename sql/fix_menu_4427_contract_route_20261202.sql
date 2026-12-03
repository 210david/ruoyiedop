-- ============================================================
-- 修复：采购合同管理菜单打开白板、页签标题显示为"合同和订单管理"
-- 日期：2026-12-02
-- 根因：sys_menu 4427（合同和订单管理，隐藏目录，无子菜单）与
--       4428（采购合同管理，pms/contract/index）同为采购管理(4197)
--       直下级且 path 均为 contract，路由 /pms/contract 被空目录
--       4427 抢先注册，导致页面匹配到无内容的 ParentView 路由。
-- 修复：删除空目录 4427 及其角色授权残留（各分支库已验证无子菜单）。
-- 适用：ruoyi_yddf / ruoyi_yhny / ruoyi_ylsp 等存在 4427 的库
-- ============================================================

DELETE FROM sys_role_menu WHERE menu_id = 4427;

DELETE FROM sys_menu WHERE menu_id = 4427 AND menu_type = 'M';
