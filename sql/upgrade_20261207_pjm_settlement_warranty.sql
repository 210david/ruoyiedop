-- ---------------------------------------------------------------------------
-- 项目立项/回款：结算金额、质保金、质保到期日、回款类型、质保金到期提醒
--
-- 变更内容：
--   pjm_project:
--     settlement_amount   实际结算金额(元)
--     warranty_amount     合同质保金额(元)
--     warranty_percent    质保金百分比(%)
--     warranty_end_date   质保到期日（默认竣工验收 + 24 个月，可修改）
--   pjm_payment:
--     receipt_type        款项类型（1=工程进度款 2=质保金收回 3=其他，默认 1）
--   sys_config:
--     pjm.warranty.remind.days  质保金到期提前提醒天数（默认 30）
--   sys_dict_data:
--     sys_message_biz_source 增加 pjm=项目管理
--   sys_job:
--     pjmWarrantyRemindTask.scanWarrantyDue  质保金到期提醒扫描（每天 8 点，按项目去重）
--
-- 执行方式（幂等，可重复执行）：
--   mysql -uroot -p ruoyi_lyjs < sql/upgrade_20261207_pjm_settlement_warranty.sql
--   mysql -uroot -p edop_jsly  < sql/upgrade_20261207_pjm_settlement_warranty.sql
-- ---------------------------------------------------------------------------

DROP PROCEDURE IF EXISTS p_add_pjm_column;
DELIMITER $$
CREATE PROCEDURE p_add_pjm_column(IN p_table VARCHAR(64), IN p_col VARCHAR(64), IN p_def TEXT)
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = DATABASE() AND table_name = p_table AND column_name = p_col
  ) THEN
    SET @ddl = CONCAT('ALTER TABLE `', p_table, '` ADD COLUMN ', p_def);
    PREPARE stmt FROM @ddl;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
  END IF;
END$$
DELIMITER ;

CALL p_add_pjm_column('pjm_project', 'settlement_amount',
  '`settlement_amount` decimal(18,2) DEFAULT ''0.00'' COMMENT ''实际结算金额(元)'' AFTER `contract_amount`');
CALL p_add_pjm_column('pjm_project', 'warranty_amount',
  '`warranty_amount` decimal(18,2) DEFAULT ''0.00'' COMMENT ''合同质保金额(元)'' AFTER `settlement_amount`');
CALL p_add_pjm_column('pjm_project', 'warranty_percent',
  '`warranty_percent` decimal(5,2) DEFAULT ''0.00'' COMMENT ''质保金百分比(%)'' AFTER `warranty_amount`');
CALL p_add_pjm_column('pjm_project', 'warranty_end_date',
  '`warranty_end_date` date DEFAULT NULL COMMENT ''质保到期日'' AFTER `warranty_percent`');
CALL p_add_pjm_column('pjm_payment', 'receipt_type',
  '`receipt_type` char(1) DEFAULT ''1'' COMMENT ''款项类型：1工程进度款 2质保金收回 3其他'' AFTER `period_no`');

DROP PROCEDURE IF EXISTS p_add_pjm_column;

-- 质保金到期提前提醒天数（可在系统参数中修改）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '质保金到期提前提醒天数', 'pjm.warranty.remind.days', '30', 'N', 'admin', NOW(), '质保到期前N天在消息中心生成质保金收回提醒'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'pjm.warranty.remind.days');

-- 消息中心业务来源字典：项目管理
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 11, '项目管理', 'pjm', 'sys_message_biz_source', '', 'primary', 'N', '0', 'admin', NOW(), '项目管理业务消息'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'sys_message_biz_source' AND dict_value = 'pjm');

-- 质保金到期提醒定时任务（每天 8 点）
INSERT INTO sys_job (job_name, job_group, module_key, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark)
SELECT '质保金到期提醒扫描', 'DEFAULT', 'pjm', 'pjmWarrantyRemindTask.scanWarrantyDue', '0 0 8 * * ?', '3', '1', '0', 'admin', NOW(), '扫描质保即将到期且质保金未收完的项目，生成消息中心提醒（同项目未处理提醒去重）'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_job WHERE invoke_target = 'pjmWarrantyRemindTask.scanWarrantyDue');

-- 校验
SELECT column_name, column_type, column_comment
  FROM information_schema.columns
 WHERE table_schema = DATABASE()
   AND table_name = 'pjm_project'
   AND column_name IN ('settlement_amount', 'warranty_amount', 'warranty_percent', 'warranty_end_date')
 ORDER BY ordinal_position;
SELECT column_name, column_type, column_comment
  FROM information_schema.columns
 WHERE table_schema = DATABASE()
   AND table_name = 'pjm_payment'
   AND column_name = 'receipt_type';
SELECT job_name, invoke_target, cron_expression, status FROM sys_job WHERE invoke_target = 'pjmWarrantyRemindTask.scanWarrantyDue';
