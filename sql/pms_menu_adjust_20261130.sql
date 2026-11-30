-- =============================================================
-- 采购管理菜单调整
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 1) 「经营流水」更名为「采购业务流水」
-- 2) 「付款流水统计」「采购业务流水」移动到「编号规则」前面
--    （采购管理(4197) 下直属菜单，次序 7、8；编号规则顺延为 9）
-- 幂等：重复执行结果一致
-- =============================================================

-- 0. 自检环境
SELECT COUNT(*) AS check_dwx FROM sys_menu WHERE menu_id = 4197 AND menu_name = '采购管理';

-- 1. 更名
UPDATE sys_menu SET menu_name = '采购业务流水' WHERE menu_id = 907161;

-- 2. 编号规则顺延，腾出 7/8
UPDATE sys_menu SET order_num = 9 WHERE menu_id = 4462 AND parent_id = 4197;

-- 3. 移动到采购管理目录、编号规则(原7)之前
UPDATE sys_menu SET parent_id = 4197, order_num = 7 WHERE menu_id = 907140;
UPDATE sys_menu SET parent_id = 4197, order_num = 8 WHERE menu_id = 907161;

-- 4. 自检
SELECT menu_id, menu_name, parent_id, order_num, path, component
FROM sys_menu WHERE parent_id = 4197 ORDER BY order_num;

SELECT menu_id, menu_name, parent_id, order_num, path, component
FROM sys_menu WHERE parent_id = 4441 ORDER BY order_num;
