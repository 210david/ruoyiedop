-- 注册 BI 指标快照与对账定时任务（原先仅有预警任务）
USE RUOYI_YDDF;

DELETE FROM sys_job WHERE job_id IN (124, 125);

INSERT INTO sys_job (job_id, job_name, job_group, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark) VALUES
(124, 'BI指标日快照', 'DEFAULT', 'biMetricSnapshotTask.snapshotMetrics', '0 0 1 * * ?', '3', '1', '0', 'admin', NOW(), '每日01:00落T-1指标快照，调用各模块 IModuleStatsProvider（PRD F1.2）'),
(125, 'BI指标对账', 'DEFAULT', 'biMetricSnapshotTask.checkMetrics', '0 30 1 * * ?', '3', '1', '0', 'admin', NOW(), '每日01:30比对快照与实时计算值，差异写 bi_metric_check_log（PRD F6）');

SELECT job_id, job_name, invoke_target, cron_expression, status FROM sys_job WHERE job_id IN (123, 124, 125);
