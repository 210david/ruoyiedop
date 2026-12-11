-- ============================================================
-- EDOP YLSP 数据库增量升级脚本  2026-12-11
-- 唯一入口：本文件（幂等，可重复执行）
-- 前置：upgrade_20261208_all.sql 已执行（2026-12-08 生产包）
-- 目标库：edop_ylsp
-- 章节：
--   [92.11] 上传上限统一 80MB：后台参数 system.upload.maxFileSizeMb
--           置为 80，与 nginx client_max_body_size 80m 对齐
--           （前端组件上限由代码同步调整，已随 jar/dist 发布）
--   [92.12] 司机台账补齐 flow_instance_id 列：修复司机管理页
--           “Unknown column 'flow_instance_id' in 'field list'”
--           （建表 DDL 遗漏该列，列表查询与流程写回均依赖）
--   [98]    sys_db_version 版本登记
--   [99]    升级后自检（4 项只读 PASS/FAIL）
-- 注意：升级后重启后端；用户退出重新登录（权限登录时加载）
-- ============================================================

SELECT 'SCRIPT_VERSION 20261211_YLSP_R1' AS script_version;

-- =====================================================================
-- [92.11] 上传上限统一 80MB（2026-12-11）
-- 参数已存在时更新为 80，缺失时按 80 插入；幂等。
-- =====================================================================
INSERT INTO `sys_config`
    (`config_name`, `config_key`, `config_value`, `config_type`, `remark`, `create_by`, `create_time`)
SELECT '单文件上传上限(MB)', 'system.upload.maxFileSizeMb', '80', 'N',
       '各模块上传文件大小上限，需与 nginx client_max_body_size 保持一致（当前 80m）', 'admin', sysdate()
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_config` WHERE `config_key` = 'system.upload.maxFileSizeMb'
);

UPDATE `sys_config`
SET `config_value` = '80',
    `remark` = '各模块上传文件大小上限，需与 nginx client_max_body_size 保持一致（当前 80m）'
WHERE `config_key` = 'system.upload.maxFileSizeMb';

-- =====================================================================
-- [92.12] 司机台账补齐 flow_instance_id 列（2026-12-11）
-- 列定义与 biz_oa_vehicle / biz_oa_seal 保持一致：
--   flow_instance_id varchar(64) DEFAULT NULL COMMENT '关联流程实例ID(预留)'
-- 仅补列，不改动任何业务数据；幂等。
-- =====================================================================
SET @col_exists := (SELECT COUNT(*)
    FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME   = 'biz_oa_driver'
      AND COLUMN_NAME  = 'flow_instance_id');
SET @ddl := IF(@col_exists > 0,
    'SELECT ''biz_oa_driver.flow_instance_id already exists, skipped'' AS item',
    'ALTER TABLE biz_oa_driver
         ADD COLUMN flow_instance_id varchar(64) DEFAULT NULL
         COMMENT ''关联流程实例ID(预留)'' AFTER status');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- =====================================================================
-- [98] 版本登记（sys_db_version）
-- =====================================================================
INSERT INTO sys_db_version (script_name, script_version, checksum, applied_at, applied_by)
SELECT 'upgrade_20261211_all.sql', '20261211_YLSP_R1', 'BY_DEPLOY_SCRIPT', NOW(), CURRENT_USER()
ON DUPLICATE KEY UPDATE checksum = 'BY_DEPLOY_SCRIPT', applied_at = NOW(), applied_by = CURRENT_USER();

-- =====================================================================
-- [99] 升级后自检（只读，4 项全 PASS 才算成功）
-- =====================================================================

-- 99-01 上传上限参数值为 80
SELECT 'UPLOAD_MAX_80MB' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_config WHERE config_key = 'system.upload.maxFileSizeMb' AND config_value = '80';

-- 99-02 司机表 flow_instance_id 列存在且类型 varchar(64)
SELECT 'OA_DRIVER_FLOW_COLUMN' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME   = 'biz_oa_driver'
  AND COLUMN_NAME  = 'flow_instance_id'
  AND COLUMN_TYPE  = 'varchar(64)';

-- 99-03 司机列表查询关键字段完整（flow_title/flow_running 子查询依赖的列均存在）
SELECT 'OA_DRIVER_QUERY_COLUMNS' AS check_item,
       CASE WHEN COUNT(*) = 7 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME   = 'biz_oa_driver'
  AND COLUMN_NAME IN ('status','flow_instance_id','attachment','del_flag','driver_name','phone','license_expire');

-- 99-04 版本登记记录存在
SELECT 'DB_VERSION_REGISTERED' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_db_version WHERE script_name = 'upgrade_20261211_all.sql';
