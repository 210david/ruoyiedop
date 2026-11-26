-- =============================================================
-- 销售开单出库 / 销售退货入库 状态口径升级
-- 日期：2026-11-26
-- 说明：
--   1. 销售开单状态字典 3/4 改标签为「部分出库发货 / 已出库发货」，码值不变，
--      报表口径 IN('2','3','4') 不受影响；
--   2. 退货状态字典新增 5=部分退货入库、6=已退货入库；
--   3. 退货明细增加 stock_in_qty（已入库数量），用于区分部分入库与全部入库；
--   4. 历史已入库退货单明细按 return_qty 初始化，退货单状态置为 6；
--   5. 全程幂等，可重复执行。
-- =============================================================

-- ---------- 1. 销售开单状态标签（只改标签，不改码值） ----------
UPDATE `sys_dict_data`
   SET `dict_label` = '部分出库发货', `list_class` = 'warning',
       `remark` = '部分明细已出库，剩余可继续出库'
 WHERE `dict_type` = 'marketing_order_status' AND `dict_value` = '3';

UPDATE `sys_dict_data`
   SET `dict_label` = '已出库发货', `list_class` = 'success',
       `remark` = '订单明细已全部出库'
 WHERE `dict_type` = 'marketing_order_status' AND `dict_value` = '4';

-- ---------- 2. 退货状态字典新增 5 / 6 ----------
INSERT INTO `sys_dict_data`
    (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`,
     `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 6, '部分退货入库', '5', 'marketing_return_status', '', 'warning', 'N', '0',
       'admin', sysdate(), '部分退货明细已入库，剩余可继续入库'
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_dict_data`
    WHERE `dict_type` = 'marketing_return_status' AND `dict_value` = '5'
)
AND EXISTS (SELECT 1 FROM `sys_dict_type` WHERE `dict_type` = 'marketing_return_status');

INSERT INTO `sys_dict_data`
    (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`,
     `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 7, '已退货入库', '6', 'marketing_return_status', '', 'success', 'N', '0',
       'admin', sysdate(), '退货明细已全部入库'
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_dict_data`
    WHERE `dict_type` = 'marketing_return_status' AND `dict_value` = '6'
)
AND EXISTS (SELECT 1 FROM `sys_dict_type` WHERE `dict_type` = 'marketing_return_status');

-- ---------- 3. 退货明细增加已入库数量 ----------
SET @col_exists = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'stock_in_qty'
);
SET @sql = IF(@col_exists = 0,
  'ALTER TABLE mk_order_return_item ADD COLUMN stock_in_qty decimal(14,2) DEFAULT 0 COMMENT ''已入库数量'' AFTER return_qty',
  'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- ---------- 4. 历史数据：已有 return_in 库存日志的退货单，明细按退货量回填 ----------
UPDATE mk_order_return_item i
JOIN mk_order_return r ON r.return_id = i.return_id
JOIN (
    SELECT DISTINCT ref_order_no FROM wms_inventory_log WHERE change_type = 'return_in'
) l ON l.ref_order_no = r.return_no
SET i.stock_in_qty = IFNULL(i.return_qty, 0)
WHERE IFNULL(i.stock_in_qty, 0) = 0;

UPDATE mk_order_return r
JOIN (
    SELECT DISTINCT ref_order_no FROM wms_inventory_log WHERE change_type = 'return_in'
) l ON l.ref_order_no = r.return_no
SET r.return_status = '6'
WHERE r.return_status = '1';

-- ---------- 校验 ----------
-- SELECT dict_value, dict_label, dict_sort FROM sys_dict_data
--  WHERE dict_type IN ('marketing_order_status','marketing_return_status') ORDER BY dict_type, dict_sort;
-- SELECT return_id, return_no, return_status FROM mk_order_return WHERE return_status IN ('5','6');
