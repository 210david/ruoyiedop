-- ============================================================
-- EDOP CFSP hotfix  2026-12-01 (2)
-- 营销管理：投标管理 / 营销经营流水 菜单归属修正
--
-- 1) 营销经营流水（billFlow）
--    页面 mk/billFlow/index 调用 /mk/billFlow，后端要求 mk:billFlow:list。
--    9064630 权限码正确但被隐藏；9064629 权限码误配为 pms 且错误授予采购团队。
--    处理：9064630 改为显示；业务经理(103)保留访问；删除 9064629 及其授权。
--
-- 2) 招投标档案（bid）
--    905886 投标管理（bid:* 情报模块，启用）与 9062200 招投标档案（marketing:bid:*，停用）
--    同为隐藏目录且 path 均为 bid。
--    处理：9062200 改 path 为 bidArchive，消除同路径；保留停用状态与历史数据。
--
-- 幂等：重复执行无副作用。
-- ============================================================

UPDATE sys_menu SET visible = '0' WHERE menu_id = 9064630;

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 103, 9064630 FROM DUAL
 WHERE EXISTS (SELECT 1 FROM sys_role WHERE role_id = 103)
   AND NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id = 103 AND menu_id = 9064630);

DELETE FROM sys_role_menu WHERE menu_id = 9064629;
DELETE FROM sys_menu WHERE menu_id = 9064629 AND menu_type = 'C';

UPDATE sys_menu SET path = 'bidArchive' WHERE menu_id = 9062200 AND path = 'bid';
