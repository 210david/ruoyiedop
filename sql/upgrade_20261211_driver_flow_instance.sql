-- ============================================================================
-- 升级脚本：司机台账补充 flow_instance_id 列
-- 日期：2026-12-11
-- 问题：生产环境司机管理页面报错
--       “数据保存失败: Unknown column 'flow_instance_id' in 'field list'”
-- 根因：流程绑定功能上线时，biz_oa_vehicle / biz_oa_seal 的建表 DDL 均已包含
--       flow_instance_id，但 biz_oa_driver 的建表 DDL 漏掉了该列；
--       而 OaDriverMapper.selectOaDriverVo 的列表查询、
--       OaFlowBindListener 的流程写回（UPDATE biz_oa_driver SET flow_instance_id = ...）
--       都会引用该列，导致司机管理页查询与保存均报错。
-- 说明：本脚本幂等，可重复执行；仅补列，不改动任何业务数据。
-- ============================================================================

-- 幂等补列：biz_oa_driver.flow_instance_id
SET @col_exists := (SELECT COUNT(*)
    FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME   = 'biz_oa_driver'
      AND COLUMN_NAME  = 'flow_instance_id');
SET @ddl := IF(@col_exists > 0,
    'SELECT ''biz_oa_driver.flow_instance_id 已存在，跳过'' AS item',
    'ALTER TABLE biz_oa_driver
         ADD COLUMN flow_instance_id varchar(64) DEFAULT NULL
         COMMENT ''关联流程实例ID(预留)'' AFTER status');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ----------------------------------------------------------------------------
-- 自检：应返回 PASS
-- ----------------------------------------------------------------------------
SELECT 'biz_oa_driver.flow_instance_id 列' AS item,
       IF(COUNT(*) > 0, 'PASS', 'FAIL') AS status
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME   = 'biz_oa_driver'
  AND COLUMN_NAME  = 'flow_instance_id';

-- 参照列定义（与 biz_oa_vehicle / biz_oa_seal 保持一致）：
--   flow_instance_id varchar(64) DEFAULT NULL COMMENT '关联流程实例ID(预留)'
