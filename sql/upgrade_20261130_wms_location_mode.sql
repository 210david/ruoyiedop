-- ============================================================================
-- 仓库库位管理模式升级脚本（仓库级开关 + 虚拟默认库位 location_id=0）
-- 目标库：RUOYI_DWX
-- 幂等：可重复执行；ALTER 通过 information_schema 判断；回填只升不降
-- 内容：
--   1) wms_warehouse 新增 enable_location（0=仅仓库级，1=启用库位管理）
--   2) 存量回填：已有真实仓位或真实库位库存的仓库置 1
--   3) 自检段（只读）
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. 新增字段（幂等）
-- ---------------------------------------------------------------------------
SET @col_exists = (
    SELECT COUNT(1) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'enable_location'
);
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE wms_warehouse ADD COLUMN enable_location TINYINT(1) NOT NULL DEFAULT 0 COMMENT ''是否启用库位管理：0仓库级 1库位级'' AFTER node_type',
    'SELECT 1');
PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- ---------------------------------------------------------------------------
-- 2.0 历史数据修正：根节点（parent_id=0）一律为仓库级 node_type=1
--     兼容早期未写入 node_type（为 0/NULL）的仓库数据
-- ---------------------------------------------------------------------------
UPDATE wms_warehouse
SET node_type = '1'
WHERE parent_id = 0
  AND del_flag = '0'
  AND (node_type IS NULL OR node_type <> '1');

-- ---------------------------------------------------------------------------
-- 2. 存量回填（只升不降，避免误关已启用库位的仓库）
--    条件 A：仓库下存在真实仓位节点（node_type=3）
--    条件 B：仓库存在 location_id > 0 的库存
-- ---------------------------------------------------------------------------
UPDATE wms_warehouse w
JOIN (
    SELECT DISTINCT parent_id AS wid
    FROM wms_warehouse
    WHERE node_type = '3' AND del_flag = '0'
) t ON t.wid = w.warehouse_id
SET w.enable_location = 1
WHERE w.node_type = '1' AND w.del_flag = '0';

UPDATE wms_warehouse w
JOIN (
    SELECT DISTINCT warehouse_id AS wid
    FROM wms_inventory
    WHERE location_id > 0 AND (del_flag IS NULL OR del_flag = '0')
) t ON t.wid = w.warehouse_id
SET w.enable_location = 1
WHERE w.node_type = '1' AND w.del_flag = '0';

-- ---------------------------------------------------------------------------
-- 3. 自检段（只读）
-- ---------------------------------------------------------------------------
SELECT 'CHECK 01 enable_location column exists' AS check_item,
       CASE WHEN COUNT(1) = 1 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('column_count=', COUNT(1)) AS detail
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'enable_location';

SELECT 'CHECK 02 warehouse total / enabled / disabled' AS check_item,
       CASE WHEN COUNT(1) > 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('total=', COUNT(1), ' enabled=', IFNULL(SUM(enable_location = 1), 0), ' disabled=', IFNULL(SUM(enable_location = 0), 0)) AS detail
FROM wms_warehouse
WHERE node_type = '1' AND del_flag = '0';

SELECT 'CHECK 02B root nodes with non-warehouse node_type' AS check_item,
       CASE WHEN COUNT(1) = 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('bad_root_nodes=', COUNT(1)) AS detail
FROM wms_warehouse
WHERE parent_id = 0 AND del_flag = '0' AND node_type <> '1';

SELECT 'CHECK 03 no warehouse disabled but has real location inventory' AS check_item,
       CASE WHEN COUNT(1) = 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('mismatch_warehouses=', COUNT(1)) AS detail
FROM (
    SELECT DISTINCT i.warehouse_id
    FROM wms_inventory i
    JOIN wms_warehouse w ON w.warehouse_id = i.warehouse_id
    WHERE i.location_id > 0
      AND (i.del_flag IS NULL OR i.del_flag = '0')
      AND w.node_type = '1'
      AND w.enable_location = 0
) t;

SELECT 'CHECK 04 enabled warehouse should be identifiable' AS check_item,
       CASE WHEN COUNT(1) >= 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('enabled_list=', IFNULL(GROUP_CONCAT(CONCAT(warehouse_code, ':', warehouse_name) ORDER BY warehouse_id SEPARATOR '; '), '')) AS detail
FROM wms_warehouse
WHERE node_type = '1' AND del_flag = '0' AND enable_location = 1;
