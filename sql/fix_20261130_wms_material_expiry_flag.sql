-- ============================================================================
-- 物料效期管理标识统一修正
-- 背景：wms_material.is_expiry_manage 同时存在 Y/N 与 1/0 两种写法，
--       系统代码只识别 1/0，导致 Y 标识的物料被当作非效期物料处理。
-- 目标库：RUOYI_DWX
-- 幂等：可重复执行；执行前备份到 wms_material_expiry_bak_20261130
-- ============================================================================

-- 1. 备份（仅首次创建时写入当时快照）
CREATE TABLE IF NOT EXISTS wms_material_expiry_bak_20261130 AS
SELECT material_id, material_code, material_name, is_expiry_manage, NOW() AS backup_time
FROM wms_material;

-- 2. 统一为 1/0
UPDATE wms_material SET is_expiry_manage = '1' WHERE is_expiry_manage = 'Y';
UPDATE wms_material SET is_expiry_manage = '0' WHERE is_expiry_manage = 'N';
UPDATE wms_material SET is_expiry_manage = '0'
WHERE is_expiry_manage IS NULL OR is_expiry_manage = '';

-- 3. 自检（只读）
SELECT 'CHECK 01 only 1/0 remained' AS check_item,
       CASE WHEN COUNT(1) = 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('bad_rows=', COUNT(1)) AS detail
FROM wms_material
WHERE is_expiry_manage NOT IN ('0', '1') OR is_expiry_manage IS NULL;

SELECT 'CHECK 02 expiry-enabled material count' AS check_item,
       'INFO' AS result,
       CONCAT('expiry_enabled=', COUNT(1)) AS detail
FROM wms_material
WHERE is_expiry_manage = '1';

SELECT 'CHECK 03 expiry material with empty-batch inventory' AS check_item,
       'INFO' AS result,
       CONCAT('rows=', COUNT(1)) AS detail
FROM wms_inventory i
JOIN wms_material m ON m.material_id = i.material_id
WHERE m.is_expiry_manage = '1'
  AND (i.batch_no IS NULL OR i.batch_no = '')
  AND (i.del_flag IS NULL OR i.del_flag = '0');
