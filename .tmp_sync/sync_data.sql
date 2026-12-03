-- =====================================================================
-- 跨仓同步数据脚本：仓库/营销/采购模块（幂等，可重复执行）
-- 适用：cfsp / yddf / lyjs / yhny / ylsp / master
-- 说明：菜单采用自动ID，父菜单沿用各库通用ID（4000营销管理 / 4197采购管理 / 4441采购订单执行 / 4487销售订单执行）
-- =====================================================================

-- ---------------------------------------------------------------
-- 1. 移库升级为仓库调拨：存量回填 + 索引（幂等）
-- ---------------------------------------------------------------
UPDATE wms_move_order SET from_warehouse_id = warehouse_id WHERE from_warehouse_id IS NULL;
UPDATE wms_move_order SET to_warehouse_id = warehouse_id WHERE to_warehouse_id IS NULL;

SET @im1 = (SELECT COUNT(1) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_move_order' AND INDEX_NAME='idx_move_from_wh');
SET @imd1 = IF(@im1 = 0, 'ALTER TABLE wms_move_order ADD KEY idx_move_from_wh (from_warehouse_id)', 'SELECT 1');
PREPARE sm1 FROM @imd1; EXECUTE sm1; DEALLOCATE PREPARE sm1;

SET @im2 = (SELECT COUNT(1) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_move_order' AND INDEX_NAME='idx_move_to_wh');
SET @imd2 = IF(@im2 = 0, 'ALTER TABLE wms_move_order ADD KEY idx_move_to_wh (to_warehouse_id)', 'SELECT 1');
PREPARE sm2 FROM @imd2; EXECUTE sm2; DEALLOCATE PREPARE sm2;

-- ---------------------------------------------------------------
-- 2. 物料效期标识统一为 1/0
-- ---------------------------------------------------------------
UPDATE wms_material SET is_expiry_manage = '1' WHERE is_expiry_manage = 'Y';
UPDATE wms_material SET is_expiry_manage = '0' WHERE is_expiry_manage IN ('N', '');
UPDATE wms_material SET is_expiry_manage = '0' WHERE is_expiry_manage IS NULL;

-- ---------------------------------------------------------------
-- 3. 库存策略（负库存）
-- ---------------------------------------------------------------
INSERT INTO sys_config (config_name, config_key, config_value, config_type, remark, create_by, create_time)
SELECT '库存政策-允许负库存', 'wms.stock.allowNegative', '1', 'N',
       '1=允许负库存（库存不足扣成负数，先出库后补货），0=不允许；仓库表 allow_negative 可按仓库覆盖',
       'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'wms.stock.allowNegative');

DELETE FROM sys_config WHERE config_key = 'mk.stock.checkStock';

-- ---------------------------------------------------------------
-- 4. 收货验收去审核 + 去自动入库：历史数据迁移
-- ---------------------------------------------------------------
UPDATE pms_receive
SET status = CASE WHEN IFNULL(unqualified_qty, 0) > 0 THEN '1' ELSE '2' END
WHERE status = '5';

UPDATE pms_receive r
JOIN wms_inbound_order i ON i.order_id = r.inbound_order_id
SET r.inbound_order_id = NULL
WHERE i.status = '0' AND i.remark LIKE '收货单 %验收通过自动生成';

UPDATE wms_inbound_order
SET status = '4',
    remark = CONCAT(remark, '（已作废：验收不再生成入库单）')
WHERE status = '0' AND remark LIKE '收货单 %验收通过自动生成';

-- ---------------------------------------------------------------
-- 5. 采购退货去自动出库单：历史数据迁移
-- ---------------------------------------------------------------
UPDATE pms_return r
JOIN wms_outbound_order o ON o.order_id = r.outbound_order_id
SET r.outbound_order_id = NULL
WHERE o.status = '0' AND o.remark LIKE '退货单 %审批通过自动生成';

UPDATE wms_outbound_order
SET status = '4',
    remark = CONCAT(remark, '（已作废：退货审批不再自动生成出库单）')
WHERE status = '0' AND remark LIKE '退货单 %审批通过自动生成';

-- ---------------------------------------------------------------
-- 6. 库存变动类型字典补齐
-- ---------------------------------------------------------------
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 16, '采购退货出库', 'return_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '采购退货一键出库流水'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'return_out');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 17, '换货作废回补', 'exchange_void_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '换货单作废：回补换发出库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_in');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 18, '换货作废扣回', 'exchange_void_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '换货单作废：扣回换回入库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_out');

-- ---------------------------------------------------------------
-- 7. 菜单：采购业务流水（采购管理 → 采购订单执行）
-- ---------------------------------------------------------------
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '采购业务流水', 4441, 8, 'billFlow', 'pms/billFlow/index', 1, 0, 'C', '0', '0', 'pms:billFlow:list', 'chart', 'admin', NOW(), '采购经营流水（采购订单/采购冲红）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pms:billFlow:list');

UPDATE sys_menu SET menu_name = '采购业务流水', parent_id = 4441, order_num = 8, path = 'billFlow',
       component = 'pms/billFlow/index', menu_type = 'C', visible = '0', status = '0'
WHERE perms = 'pms:billFlow:list';

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, (SELECT menu_id FROM sys_menu WHERE perms = 'pms:billFlow:list' LIMIT 1)
FROM sys_role_menu rm
WHERE rm.menu_id = 4441
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id
      AND x.menu_id = (SELECT menu_id FROM sys_menu WHERE perms = 'pms:billFlow:list' LIMIT 1));

-- ---------------------------------------------------------------
-- 8. 菜单：营销经营流水（营销管理）
-- ---------------------------------------------------------------
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '营销经营流水', 4000, 10, 'billFlow', 'mk/billFlow/index', 1, 0, 'C', '0', '0', 'mk:billFlow:list', 'chart', 'admin', NOW(), '营销经营流水（销售业务）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'mk:billFlow:list');

UPDATE sys_menu SET menu_name = '营销经营流水', parent_id = 4000, order_num = 10, path = 'billFlow',
       component = 'mk/billFlow/index', menu_type = 'C', visible = '0', status = '0'
WHERE perms = 'mk:billFlow:list';

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, (SELECT menu_id FROM sys_menu WHERE perms = 'mk:billFlow:list' LIMIT 1)
FROM sys_role_menu rm
WHERE rm.menu_id = 4000
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id
      AND x.menu_id = (SELECT menu_id FROM sys_menu WHERE perms = 'mk:billFlow:list' LIMIT 1));

-- ---------------------------------------------------------------
-- 9. 菜单：收款流水统计（营销管理）+ 导出按钮
-- ---------------------------------------------------------------
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '收款流水统计', 4000, 9, 'customerAr', 'mk/customerAr/index', 1, 0, 'C', '0', '0', 'mk:customerAr:list', 'money', 'admin', NOW(), '按客户统计累计应收/累计已收/当前剩余应收'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'mk:customerAr:list');

UPDATE sys_menu SET menu_name = '收款流水统计', parent_id = 4000, order_num = 9, path = 'customerAr',
       component = 'mk/customerAr/index', menu_type = 'C', visible = '0', status = '0'
WHERE perms = 'mk:customerAr:list';

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, (SELECT menu_id FROM sys_menu WHERE perms = 'mk:customerAr:list' LIMIT 1)
FROM sys_role_menu rm
WHERE rm.menu_id = 4000
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id
      AND x.menu_id = (SELECT menu_id FROM sys_menu WHERE perms = 'mk:customerAr:list' LIMIT 1));

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '收款流水导出', (SELECT menu_id FROM sys_menu WHERE perms = 'mk:customerAr:list' LIMIT 1), 1, '#', '', 1, 0, 'F', '0', '0', 'mk:customerAr:export', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'mk:customerAr:export');

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, (SELECT menu_id FROM sys_menu WHERE perms = 'mk:customerAr:export' LIMIT 1)
FROM sys_role_menu rm
WHERE rm.menu_id = (SELECT menu_id FROM sys_menu WHERE perms = 'mk:customerAr:list' LIMIT 1)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id
      AND x.menu_id = (SELECT menu_id FROM sys_menu WHERE perms = 'mk:customerAr:export' LIMIT 1));

-- ---------------------------------------------------------------
-- 10. 自检
-- ---------------------------------------------------------------
SELECT 'wms_warehouse.enable_location' AS check_item, IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_warehouse' AND COLUMN_NAME='enable_location';
SELECT 'wms_warehouse.allow_negative' AS check_item, IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_warehouse' AND COLUMN_NAME='allow_negative';
SELECT 'wms_goods_category table' AS check_item, IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_goods_category';
SELECT 'sys_config wms.stock.allowNegative' AS check_item, IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM sys_config WHERE config_key='wms.stock.allowNegative';
SELECT menu_id, menu_name, parent_id, path, component, perms FROM sys_menu
WHERE perms IN ('pms:billFlow:list','mk:billFlow:list','mk:customerAr:list','mk:customerAr:export');
