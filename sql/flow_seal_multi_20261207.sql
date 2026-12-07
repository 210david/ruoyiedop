-- ============================================================
-- 用印申请印章多选配套升级（幂等）
-- 日期：2026-12-07
-- 背景：印章选择改为多选（名称以「、」拼接存储），需加宽 seal_name 列宽，
--       并同步表单字段定义长度；OaFlowBindListener.bindSeal 已改为按「、」
--       拆分逐枚关联 biz_oa_seal
-- 执行：mysql -u<用户> -p <库名> < flow_seal_multi_20261207.sql
-- ============================================================

SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_seal_multi_upgrade;
DELIMITER $$
CREATE PROCEDURE sp_seal_multi_upgrade()
BEGIN
  -- 1. 用印表单数据表 seal_name 列加宽到 1000（表名以 flow_form.table_name 为准，兼容 flow_data_17 / flow_data_seal_apply）
  IF EXISTS (SELECT 1 FROM information_schema.COLUMNS
              WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_data_17'
                AND COLUMN_NAME = 'seal_name'
                AND CHARACTER_MAXIMUM_LENGTH < 1000) THEN
    ALTER TABLE flow_data_17 MODIFY COLUMN seal_name varchar(1000);
    SELECT 'ALTER flow_data_17.seal_name -> varchar(1000)' AS repair_result;
  END IF;

  IF EXISTS (SELECT 1 FROM information_schema.COLUMNS
              WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_data_seal_apply'
                AND COLUMN_NAME = 'seal_name'
                AND CHARACTER_MAXIMUM_LENGTH < 1000) THEN
    ALTER TABLE flow_data_seal_apply MODIFY COLUMN seal_name varchar(1000);
    SELECT 'ALTER flow_data_seal_apply.seal_name -> varchar(1000)' AS repair_result;
  END IF;

  -- 2. 表单字段定义长度同步（仅当 fields_json 中含 seal_name 且长度为 200 时替换）
  IF EXISTS (SELECT 1 FROM information_schema.TABLES
              WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_form') THEN
    UPDATE flow_form
       SET fields_json = REPLACE(fields_json,
             '"field":"seal_name","label":"用印印章","order":11,"scale":2,"table":"main","length":200',
             '"field":"seal_name","label":"用印印章","order":11,"scale":2,"table":"main","length":1000')
     WHERE del_flag = '0' AND fields_json LIKE '%"field":"seal_name"%'
       AND fields_json LIKE '%"field":"seal_name","label":"用印印章","order":11,"scale":2,"table":"main","length":200%';
    SELECT 'flow_form seal_name 字段长度同步完成' AS repair_result;
  END IF;

  SELECT 'SEAL_MULTI_UPGRADE_DONE' AS repair_result;
END$$
DELIMITER ;

CALL sp_seal_multi_upgrade();
DROP PROCEDURE IF EXISTS sp_seal_multi_upgrade;
