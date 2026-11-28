-- ============================================================
-- 修复：菜单图标引用了图标库中不存在的 svg，侧栏显示空白
-- 报价管理 icon='ticket'、车辆台账 icon='vehicle' 均不在
-- ruoyi-ui/src/assets/icons/svg/ 中，改为现有图标
-- 幂等：重复执行无实际变更
-- ============================================================

UPDATE sys_menu SET icon = 'money'    WHERE menu_id = 90650100 AND icon = 'ticket';   -- 报价管理
UPDATE sys_menu SET icon = 'shopping' WHERE menu_id = 9064684  AND icon = 'vehicle';  -- 车辆台账
