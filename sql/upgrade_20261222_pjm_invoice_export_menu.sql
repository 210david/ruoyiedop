-- ============================================================
-- 升级脚本：PJM 项目管理 - 开票管理 增加“导出”按钮权限
-- 日期：2026-12-22
-- 背景：开票管理列表新增导出功能
--       后端：POST /pjm/invoice/export，权限 pjm:invoice:export
--       前端：工具栏“导出”按钮 v-hasPermi="['pjm:invoice:export']"
--       超管（role_id=1，*:*:*）天然可见；其他角色需此按钮权限才会显示。
-- 适用库：ruoyi_lyjs（幂等，可重复执行，第二遍零新增、零报错）
-- 依赖：开票管理页面菜单（component = 'pjm/invoice/index'，通常 menu_id = 906605）
-- ============================================================
SET NAMES utf8mb4;

-- ============================================================
-- §1 定位“开票管理”页面菜单（C 类型）
--    优先固定 menu_id=906605；不存在则按 component 反查，避免挂到错误父节点
-- ============================================================
SET @invoiceMenuId = (SELECT menu_id FROM sys_menu WHERE menu_id = 906605 AND menu_type = 'C' LIMIT 1);
SET @invoiceMenuId = IFNULL(@invoiceMenuId,
    (SELECT menu_id FROM sys_menu WHERE component = 'pjm/invoice/index' AND menu_type = 'C' ORDER BY menu_id LIMIT 1));

SELECT IF(@invoiceMenuId IS NULL,
          'ERROR: 未找到开票管理页面菜单（component=pjm/invoice/index），请先执行 upgrade_20261107_pjm_invoice.sql',
          CONCAT('INFO: 开票管理 menu_id = ', @invoiceMenuId)) AS step1_locate_menu;

-- ============================================================
-- §2 新增“开票导出”按钮（F 类型，幂等：按 perms 判重）
--    order_num=7：接在现有 1~6（查询/登记/修改/删除/确认/作废）之后
-- ============================================================
INSERT INTO sys_menu
    (menu_name, parent_id, order_num, path, component, query, route_name,
     is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '开票导出', @invoiceMenuId, 7, '#', '', NULL, '',
       1, 0, 'F', '0', '0', 'pjm:invoice:export', '#', 'admin', NOW(), '开票管理-导出Excel'
FROM DUAL
WHERE @invoiceMenuId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:invoice:export');

-- ============================================================
-- §3 授权
--    3.1 已拥有“开票管理”页面的角色自动获得导出按钮（避免逐角色加权限）
--    3.2 超管角色（role_id=1）兜底
-- ============================================================
INSERT IGNORE INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON m.perms = 'pjm:invoice:export'
WHERE rm.menu_id = @invoiceMenuId;

INSERT IGNORE INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m WHERE m.perms = 'pjm:invoice:export';

-- ============================================================
-- §4 验证（正常结果：按钮数=1、父菜单为 906605、授权角色数>=1）
-- ============================================================
SELECT CONCAT('VERIFY: pjm:invoice:export 按钮数 = ', COUNT(*)) AS r
FROM sys_menu WHERE perms = 'pjm:invoice:export';

SELECT CONCAT('VERIFY: 按钮父菜单 menu_id = ', IFNULL(GROUP_CONCAT(parent_id), 'N/A')) AS r
FROM sys_menu WHERE perms = 'pjm:invoice:export';

SELECT CONCAT('VERIFY: 已授权角色数 = ', COUNT(DISTINCT role_id)) AS r
FROM sys_role_menu
WHERE menu_id IN (SELECT menu_id FROM sys_menu WHERE perms = 'pjm:invoice:export');

-- ============================================================
-- §5 回滚（如需移除导出权限时执行）
-- ============================================================
-- DELETE rm FROM sys_role_menu rm JOIN sys_menu m ON rm.menu_id = m.menu_id
--   WHERE m.perms = 'pjm:invoice:export';
-- DELETE FROM sys_menu WHERE perms = 'pjm:invoice:export';
