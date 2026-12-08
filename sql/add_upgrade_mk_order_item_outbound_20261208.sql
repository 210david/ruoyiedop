-- =====================================================================
-- EDOP YHNY 升级脚本（2026-12-08）：销售开单明细备注 + 开单出库明细级仓库
-- 目标库：开发库 RUOYI_YHNY / 生产库 edop_yhny
-- 变更点：
--   1) mk_order_item 补 warehouse_id 列：开单出库明细级发货仓库（默认一楼成品库）
--   2) mk_order_item 补 remark 列：订单明细备注（赠品说明等；生产库如已存在则跳过）
-- 幂等：可重复执行，列已存在时跳过，不报错、不动业务数据
-- 注意：执行后重启后端生效（MyBatis 映射为字段级，无缓存问题，重启仅为稳妥）
-- =====================================================================

SET NAMES utf8mb4;

-- [1] mk_order_item.warehouse_id
SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item' AND COLUMN_NAME = 'warehouse_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE mk_order_item ADD COLUMN warehouse_id bigint DEFAULT NULL COMMENT ''发货仓库ID（开单出库时按明细选择，默认一楼成品库）'' AFTER subtotal',
  'SELECT ''mk_order_item.warehouse_id already exists'' AS info');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- [2] mk_order_item.remark（生产库若缺则补齐，开发库已存在会跳过）
SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item' AND COLUMN_NAME = 'remark');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE mk_order_item ADD COLUMN remark varchar(500) DEFAULT NULL COMMENT ''明细备注（如赠品说明）''',
  'SELECT ''mk_order_item.remark already exists'' AS info');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- [3] 自检
SELECT 'CHECK_MK_ORDER_ITEM_COLS' AS item,
       (SELECT COUNT(*) FROM information_schema.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item'
           AND COLUMN_NAME IN ('warehouse_id','remark')) AS PASS_or_FAIL_2;
-- 预期：PASS_or_FAIL_2 = 2
