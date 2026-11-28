-- ============================================================
-- 20261128：质量管理下「质量主数据」更名为「质量基础设置」
-- menu_id 4728（parent 4727 质量管理），path/component 不变，仅改名称
-- ============================================================

UPDATE sys_menu
SET menu_name = '质量基础设置'
WHERE menu_id = 4728
  AND menu_name = '质量主数据';

-- 校验
SELECT menu_id, parent_id, menu_name, path, menu_type, visible, status
FROM sys_menu WHERE menu_id = 4728;
