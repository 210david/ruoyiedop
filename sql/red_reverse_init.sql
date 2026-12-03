-- =====================================================================
-- 销售开单冲红（红字反冲）初始化脚本
-- 功能：wms_outbound_order 冲红标识列 + 红冲单号规则（HC 前缀）+ 订单冲红按钮权限
-- 特性：可重复执行（幂等），生产上线直接重跑本脚本即可
-- 日期：2026-11-26
-- =====================================================================

-- 1. 出库单头表加冲红字段（information_schema 判断，MySQL 8 兼容）
SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_flag');
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_flag` char(1) DEFAULT ''0'' COMMENT ''冲红标识（0正常 1红字反冲）'' AFTER `total_qty`',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_ref_no');
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_ref_no` varchar(50) DEFAULT NULL COMMENT ''红冲关联单号（冲红单存原单号；原单非空=已冲红）'' AFTER `red_flag`',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 冲红过滤索引（可选加速）
SET @idx_exists := (SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND INDEX_NAME = 'idx_red_flag');
SET @ddl := IF(@idx_exists = 0,
    'ALTER TABLE `wms_outbound_order` ADD INDEX `idx_red_flag` (`red_flag`)',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2. 红冲出库单编号规则（HC 前缀，按天重置，4 位流水）
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, current_date_str, connector, status, create_by, create_time, remark, auto_enabled)
VALUES ('wms_outbound_red', 'wms', '红字反冲出库单号规则', 'HC', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '', '0', 'admin', NOW(), '销售开单冲红专用（红字反冲）', '1')
ON DUPLICATE KEY UPDATE rule_name = VALUES(rule_name);

-- 3. 销售订单「冲红」按钮权限（挂在销售开单 4100 下，固定 menu_id 9064628，幂等）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064628, '订单冲红', 4100, 13, '', NULL, '', '', 1, 0, 'F', '0', '0', 'marketing:order:red', '#', 'admin', NOW(), '销售开单冲红（红字反冲）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064628 OR perms = 'marketing:order:red');

-- 4. 授权管理员角色（角色 key 为 admin 的角色拥有全部权限，无需处理；如需显式授权其他角色请按 role_id 执行）
-- INSERT INTO sys_role_menu (role_id, menu_id) SELECT role_id, (SELECT menu_id FROM sys_menu WHERE perms='marketing:order:red' LIMIT 1) FROM sys_role WHERE role_key='admin';
