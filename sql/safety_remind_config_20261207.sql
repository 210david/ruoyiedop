-- ============================================================
-- 证照/车辆保险到期提醒周期配置 + 定时任务注册（幂等可重复执行）
-- 日期：2026-12-07
--
-- 内容：
--   1. sys_config 新增提醒周期配置（可在证照管理/车辆管理列表页「提醒配置」中修改）
--      - safety.cert.remind.days           证照到期提前提醒天数（默认30）
--      - oa.vehicle.insurance.remind.days  车辆保险到期提前提醒天数（默认30）
--   2. sys_dict_data 新增提醒类型 9=车辆保险到期
--   3. sys_job 注册到期提醒扫描定时任务（此前从未注册，提醒实际未运行过）：
--      - safetyRemindTask.scanExpiryRemind           安全生产到期提醒扫描（证照/特种作业/设备/应急/隐患/风险/危化品）
--      - oaVehicleRemindTask.scanVehicleInsuranceRemind 车辆保险到期提醒扫描
--      每天早上8点执行；提醒统一写入 biz_safety_remind，同类型同对象未处理提醒去重更新。
-- ============================================================

-- 1. 提醒周期配置（sys_config）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '证照到期提前提醒天数', 'safety.cert.remind.days', '30', 'N', 'admin', NOW(), '证照有效期前N天生成到期提醒，可在证照管理列表页提醒配置中修改'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'safety.cert.remind.days');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '车辆保险到期提前提醒天数', 'oa.vehicle.insurance.remind.days', '30', 'N', 'admin', NOW(), '车辆保险到期前N天生成到期提醒，可在车辆管理列表页提醒配置中修改'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'oa.vehicle.insurance.remind.days');

-- 2. 提醒类型字典：9=车辆保险到期
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 9, '车辆保险到期', '9', 'safety_remind_type', '', 'warning', 'N', '0', 'admin', NOW(), '车辆保险到期提醒'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'safety_remind_type' AND dict_value = '9');

-- 3. 定时任务注册（每天早上8点）
INSERT INTO sys_job (job_name, job_group, module_key, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark)
SELECT '安全生产到期提醒扫描', 'DEFAULT', 'safety', 'safetyRemindTask.scanExpiryRemind', '0 0 8 * * ?', '3', '1', '0', 'admin', NOW(), '证照/特种作业证/设备检验/应急物资/隐患超期/风险复评/危化品库存到期提醒扫描，同对象未处理提醒去重更新'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_job WHERE invoke_target = 'safetyRemindTask.scanExpiryRemind');

INSERT INTO sys_job (job_name, job_group, module_key, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark)
SELECT '车辆保险到期提醒扫描', 'DEFAULT', 'oa', 'oaVehicleRemindTask.scanVehicleInsuranceRemind', '0 0 8 * * ?', '3', '1', '0', 'admin', NOW(), '车辆保险到期提醒扫描，提前天数可在车辆管理提醒配置中设置'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_job WHERE invoke_target = 'oaVehicleRemindTask.scanVehicleInsuranceRemind');

-- 验收：应返回上面 4 条新增记录
SELECT config_key, config_value FROM sys_config WHERE config_key IN ('safety.cert.remind.days', 'oa.vehicle.insurance.remind.days');
SELECT job_name, invoke_target, cron_expression, status, module_key FROM sys_job WHERE invoke_target IN ('safetyRemindTask.scanExpiryRemind', 'oaVehicleRemindTask.scanVehicleInsuranceRemind');
