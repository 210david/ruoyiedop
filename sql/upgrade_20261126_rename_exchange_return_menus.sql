-- 2026-11-26 菜单名称调整（应用户要求）
-- 换货开单 -> 销售换货；订单退货 -> 销售退货
UPDATE sys_menu SET menu_name = '销售换货' WHERE menu_id = 907132 AND menu_name = '换货开单';
UPDATE sys_menu SET menu_name = '销售退货' WHERE menu_id = 4158 AND menu_name = '订单退货';
