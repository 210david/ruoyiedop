-- ============================================================
-- 一键出入库流水展示增强
-- 背景：销售开单/销售退货/销售换货/单据冲红的一键出入库均已写入
--       wms_inventory_log，但写入的是字符串业务类型，而系统字典
--       wms_change_type 只有 0~7 数字值，导致流水页"变动类型"显示 "-"。
-- 处理：1) 补齐业务类型字典；2) 修正历史出库流水 change_qty 符号。
-- 范围：仅本库 RUOYI_DWX，幂等，可重复执行。
-- ============================================================

-- 1) 销售开单一键出库（ref_order_type = sale_billing）
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 9, '销售开单出库', 'outbound', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '销售开单一键出库流水'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'outbound');

-- 2) 销售退货一键入库（ref_order_type = trade_billing）
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 10, '销售退货入库', 'return_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '销售退货一键入库流水'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'return_in');

-- 3) 销售换货换出
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 11, '销售换货出库', 'exchange_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '销售换货一键出入库-换出扣库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_out');

-- 4) 销售换货换入
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 12, '销售换货入库', 'exchange_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '销售换货一键出入库-换入入库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_in');

-- 5) 进货开单入库
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 13, '进货开单入库', 'purchase_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '进货开单一键入库流水'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'purchase_in');

-- 6) 单据冲红回补 / 退回
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 14, '冲红库存回补', 'reverse_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '销货冲红库存回补'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'reverse_in');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 15, '冲红库存退回', 'reverse_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '退货/换货冲红库存退回'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'reverse_out');

-- 7) 修正历史出库流水符号：出库 change_qty 应为负数（与销售开单口径一致）
UPDATE wms_inventory_log
SET change_qty = -ABS(change_qty)
WHERE change_type IN ('exchange_out', 'reverse_out')
  AND change_qty > 0;

-- 8) 校验
SELECT dict_value, dict_label, dict_sort, status FROM sys_dict_data
WHERE dict_type = 'wms_change_type' ORDER BY dict_sort;

SELECT change_type, COUNT(*) AS cnt, MIN(change_qty) AS min_qty, MAX(change_qty) AS max_qty
FROM wms_inventory_log GROUP BY change_type ORDER BY change_type;

-- 回滚（如需）：
-- DELETE FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value IN
--   ('outbound','return_in','exchange_out','exchange_in','purchase_in','reverse_in','reverse_out');
-- 注意：回滚字典不影响历史流水符号修正。
