-- =============================================================
-- 营销管理菜单调整
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 1) 「经营流水」更名为「营销经营流水」
-- 2) 「收款流水统计」「营销经营流水」移动到「价格与返利」之后
--    （营销管理(4000) 下直属菜单，次序 9、10；投标管理顺延为 11）
-- 幂等：重复执行结果一致
-- =============================================================

-- 0. 自检环境
SELECT COUNT(*) AS check_dwx FROM sys_menu WHERE menu_id = 4000 AND menu_name = '营销管理';

-- 1. 更名
UPDATE sys_menu SET menu_name = '营销经营流水' WHERE menu_id = 907160;

-- 2. 投标管理顺延，腾出 9/10
UPDATE sys_menu SET order_num = 11 WHERE menu_id = 905886 AND parent_id = 4000;

-- 3. 移动到营销管理目录、价格与返利(8)之后
UPDATE sys_menu SET parent_id = 4000, order_num = 9 WHERE menu_id = 907310;
UPDATE sys_menu SET parent_id = 4000, order_num = 10 WHERE menu_id = 907160;

-- 4. 自检
SELECT menu_id, menu_name, parent_id, order_num, path, component
FROM sys_menu WHERE parent_id = 4000 ORDER BY order_num;

SELECT menu_id, menu_name, parent_id, order_num, path, component
FROM sys_menu WHERE parent_id = 4487 ORDER BY order_num;
