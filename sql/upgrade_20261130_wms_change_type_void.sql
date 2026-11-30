-- ============================================================
-- 库存流水“变动类型”补全：采购退货出库 + 换货作废回滚
-- 背景：pms 退货一键出库写入 change_type='return_out'，
--       mk 换货作废写入 'exchange_void_in' / 'exchange_void_out'，
--       但 wms_change_type 字典未配这三项，流水页直接显示英文编码。
-- 处理：补齐字典项（幂等，可重复执行）。
-- 范围：仅本库 RUOYI_DWX。
-- ============================================================

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 16, '采购退货出库', 'return_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '采购退货一键出库流水'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'return_out');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 17, '换货作废回补', 'exchange_void_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '换货单作废：回补换发出库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_in');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 18, '换货作废扣回', 'exchange_void_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '换货单作废：扣回换回入库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_out');

-- 校验
SELECT dict_sort, dict_value, dict_label, list_class, status FROM sys_dict_data
WHERE dict_type = 'wms_change_type' ORDER BY dict_sort;

-- 回滚（如需）：
-- DELETE FROM sys_dict_data WHERE dict_type='wms_change_type'
--   AND dict_value IN ('return_out','exchange_void_in','exchange_void_out');
