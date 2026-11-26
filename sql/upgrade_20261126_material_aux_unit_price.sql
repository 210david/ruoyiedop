-- 2026-11-26 商品档案补充：辅助计量单位 + 默认售价（对标管家婆辉煌II TOP）
-- aux_unit  辅助计量单位名称（如：件、箱）
-- aux_rate  换算率：1 辅助单位 = aux_rate × 基本单位数量（如 1件=24瓶 则 aux_rate=24）
-- sale_price 商品默认售价（开单取价兜底：客户专属价 -> 商品默认售价 -> 手填）
USE RUOYI_DWX;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA='RUOYI_DWX' AND TABLE_NAME='wms_material' AND COLUMN_NAME='aux_unit');
SET @sql := IF(@col_exists=0,
  'ALTER TABLE wms_material ADD COLUMN aux_unit varchar(20) DEFAULT NULL COMMENT ''辅助计量单位（如：件/箱）'' AFTER unit',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA='RUOYI_DWX' AND TABLE_NAME='wms_material' AND COLUMN_NAME='aux_rate');
SET @sql := IF(@col_exists=0,
  'ALTER TABLE wms_material ADD COLUMN aux_rate decimal(18,4) DEFAULT NULL COMMENT ''辅助单位换算率（1辅助单位=aux_rate×基本单位）'' AFTER aux_unit',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA='RUOYI_DWX' AND TABLE_NAME='wms_material' AND COLUMN_NAME='sale_price');
SET @sql := IF(@col_exists=0,
  'ALTER TABLE wms_material ADD COLUMN sale_price decimal(18,2) DEFAULT NULL COMMENT ''商品默认售价'' AFTER cost_price',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
