-- BI 历史回补任务（手工执行用，默认暂停状态，避免误跑）
USE RUOYI_ZBSL;
DELETE FROM sys_job WHERE job_id = 126;
INSERT INTO sys_job (job_id, job_name, job_group, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark)
VALUES (126, 'BI历史快照回补', 'DEFAULT', 'biMetricSnapshotTask.backfillMetrics(60)', '0 0 3 1 1 ?', '3', '1', '1', 'admin', NOW(),
        '手工执行：从昨日往前回补 60 天指标快照（幂等，默认暂停，勿配置周期）');
SELECT job_id, job_name, invoke_target, status FROM sys_job WHERE job_id = 126;
