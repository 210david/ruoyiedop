-- ============================================================================
-- 移库升级为仓库调拨：源仓库 → 目标仓库
-- 目标库：RUOYI_DWX
-- 幂等：可重复执行；存量单据源/目标仓库默认回填为原 warehouse_id
-- ============================================================================

-- 1. 新增源/目标仓库字段（幂等）
SET @c1 = (SELECT COUNT(1) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order' AND COLUMN_NAME='from_warehouse_id');
SET @ddl1 = IF(@c1 = 0,
  'ALTER TABLE wms_move_order ADD COLUMN from_warehouse_id BIGINT NULL COMMENT ''源仓库ID'' AFTER move_no',
  'SELECT 1');
PREPARE s1 FROM @ddl1; EXECUTE s1; DEALLOCATE PREPARE s1;

SET @c2 = (SELECT COUNT(1) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order' AND COLUMN_NAME='to_warehouse_id');
SET @ddl2 = IF(@c2 = 0,
  'ALTER TABLE wms_move_order ADD COLUMN to_warehouse_id BIGINT NULL COMMENT ''目标仓库ID'' AFTER from_warehouse_id',
  'SELECT 1');
PREPARE s2 FROM @ddl2; EXECUTE s2; DEALLOCATE PREPARE s2;

-- 2. 存量回填
UPDATE wms_move_order
SET from_warehouse_id = warehouse_id
WHERE from_warehouse_id IS NULL;

UPDATE wms_move_order
SET to_warehouse_id = warehouse_id
WHERE to_warehouse_id IS NULL;

-- 3. 索引（幂等）
SET @i1 = (SELECT COUNT(1) FROM information_schema.STATISTICS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order' AND INDEX_NAME='idx_move_from_wh');
SET @ddl3 = IF(@i1 = 0, 'ALTER TABLE wms_move_order ADD KEY idx_move_from_wh (from_warehouse_id)', 'SELECT 1');
PREPARE s3 FROM @ddl3; EXECUTE s3; DEALLOCATE PREPARE s3;

SET @i2 = (SELECT COUNT(1) FROM information_schema.STATISTICS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order' AND INDEX_NAME='idx_move_to_wh');
SET @ddl4 = IF(@i2 = 0, 'ALTER TABLE wms_move_order ADD KEY idx_move_to_wh (to_warehouse_id)', 'SELECT 1');
PREPARE s4 FROM @ddl4; EXECUTE s4; DEALLOCATE PREPARE s4;

-- 4. 自检（只读）
SELECT 'CHECK 01 from/to warehouse columns exist' AS check_item,
       CASE WHEN COUNT(1) = 2 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('columns=', COUNT(1)) AS detail
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order'
  AND COLUMN_NAME IN ('from_warehouse_id','to_warehouse_id');

SELECT 'CHECK 02 no null from/to warehouse' AS check_item,
       CASE WHEN COUNT(1) = 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('null_rows=', COUNT(1)) AS detail
FROM wms_move_order
WHERE from_warehouse_id IS NULL OR to_warehouse_id IS NULL;
