-- ------------------------------------------------------------
-- 车辆保险：到期提醒 + 状态回写定时任务（幂等，可重复执行）
-- 说明：任务每天 8:00 先按到期日期回写保单状态，再生成到期提醒；
--       “即将到期”的判定天数取 sys_config: oa.vehicle.insurance.remind.days（默认30天）。
-- ------------------------------------------------------------
INSERT INTO sys_job (job_name, job_group, module_key, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark)
SELECT '车辆保险到期提醒扫描', 'DEFAULT', 'oa', 'oaVehicleRemindTask.scanVehicleInsuranceRemind', '0 0 8 * * ?', '3', '1', '0', 'admin', NOW(),
       '每天8点扫描车辆保险到期并回写保单状态（有效/即将到期/已过期），提前提醒天数取“提醒配置”'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_job WHERE invoke_target = 'oaVehicleRemindTask.scanVehicleInsuranceRemind');

-- 已存在但被停用时重新启用
UPDATE sys_job SET status = '0', update_time = NOW()
WHERE invoke_target = 'oaVehicleRemindTask.scanVehicleInsuranceRemind' AND status <> '0';

SELECT job_id, job_name, invoke_target, cron_expression, status
FROM sys_job WHERE invoke_target = 'oaVehicleRemindTask.scanVehicleInsuranceRemind';
