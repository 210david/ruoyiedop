-- =================================================================
-- 升级脚本：证照管理 新增"证照分类"字段（商标管理/专利管理/其它）
-- 日期：2026-12-09
-- 说明：
--   1. biz_safety_cert 增加 cert_category 字段，存量数据默认归入"其它"
--   2. 新建字典 safety_cert_category：1=商标管理 2=专利管理 3=其它
-- =================================================================

-- ----------------------------------------------------------------
-- 1. biz_safety_cert 增加 cert_category 字段（幂等）
-- ----------------------------------------------------------------
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_safety_cert' AND COLUMN_NAME = 'cert_category');
SET @sql = IF(@col_exists = 0,
  'ALTER TABLE biz_safety_cert ADD COLUMN cert_category CHAR(1) DEFAULT ''3'' NOT NULL COMMENT ''证照分类（1=商标管理 2=专利管理 3=其它）'' AFTER cert_type',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ----------------------------------------------------------------
-- 2. 新建 safety_cert_category 字典
-- ----------------------------------------------------------------
DELETE FROM sys_dict_type WHERE dict_type = 'safety_cert_category';
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) VALUES
('证照分类', 'safety_cert_category', '0', 'admin', NOW(), '证照分类：商标管理/专利管理/其它');

DELETE FROM sys_dict_data WHERE dict_type = 'safety_cert_category';
INSERT INTO sys_dict_data (dict_code, dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) VALUES
(NULL, 1, '商标管理', '1', 'safety_cert_category', '', '', 'N', '0', 'admin', NOW(), ''),
(NULL, 2, '专利管理', '2', 'safety_cert_category', '', '', 'N', '0', 'admin', NOW(), ''),
(NULL, 3, '其它',   '3', 'safety_cert_category', '', '', 'N', '0', 'admin', NOW(), '');
