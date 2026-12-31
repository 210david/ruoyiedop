-- =====================================================================
-- 工艺路线跨模块同步：工艺设计(pdm_craft_routing) 发布 → 生产管控(mms_route)
-- 参考 MBOM 下发（pdm_mbom_release → mms.receiveMbom）的衔接模式：
--   mms_route 增加 source_no 列（来源编号，存 pdm 路线编号 GX...），
--   同步落库按 source_no 幂等 upsert，保证两边数据一致。
-- 幂等可重复执行（列存在则跳过）。
-- =====================================================================

-- 一、mms_route 增加来源编号列（同步标识，普通路线为 NULL）
SET @s1 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mms_route` ADD COLUMN `source_no` VARCHAR(50) DEFAULT NULL COMMENT ''来源编号（工艺设计下发=GX开头路线编号，本模块创建=NULL）'' AFTER `remark`', 'SELECT 1') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mms_route' AND COLUMN_NAME = 'source_no');
PREPARE stmt1 FROM @s1; EXECUTE stmt1; DEALLOCATE PREPARE stmt1;

SET @s2 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mms_route` ADD INDEX `idx_mms_route_source_no` (`source_no`)', 'SELECT 1') FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mms_route' AND INDEX_NAME = 'idx_mms_route_source_no');
PREPARE stmt2 FROM @s2; EXECUTE stmt2; DEALLOCATE PREPARE stmt2;

-- 二、pdm_craft_routing 增加同步回执字段（记录同步到的制造路线ID，便于状态回写与追溯）
SET @s3 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `pdm_craft_routing` ADD COLUMN `sync_route_id` BIGINT DEFAULT NULL COMMENT ''同步到生产管控的路线ID（mms_route.route_id，未同步=NULL）'' AFTER `remark`', 'SELECT 1') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pdm_craft_routing' AND COLUMN_NAME = 'sync_route_id');
PREPARE stmt3 FROM @s3; EXECUTE stmt3; DEALLOCATE PREPARE stmt3;

-- 三、复核
SHOW COLUMNS FROM mms_route LIKE 'source_no';
SHOW INDEX FROM mms_route WHERE Key_name = 'idx_mms_route_source_no';
SHOW COLUMNS FROM pdm_craft_routing LIKE 'sync_route_id';
