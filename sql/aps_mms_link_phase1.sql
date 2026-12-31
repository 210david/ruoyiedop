-- =====================================================================
-- 计划排程（APS）↔ 生产管控（MMS）关联打通 + 产能主数据种子（2026-12-30）
-- 一、工单同步锚定列（对齐 pdm→mms_route 的 source_no/sync_id 范式）
-- 二、产能主数据种子：产能单元/班组/班次（排产与智能排程的数据锚点）
-- 幂等可重复执行
-- =====================================================================
USE ruoyi_dtsp;

-- =====================================================================
-- 一、工单同步锚定列
-- =====================================================================
-- 1. mms_work_order 增加 aps 同步锚定列（source_no 存 APS 工单号 AP...）
SET @s1 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mms_work_order` ADD COLUMN `source_no` VARCHAR(50) DEFAULT NULL COMMENT ''来源编号（计划排程下发=AP开头工单号，本模块创建=NULL）'' AFTER `remark`', 'SELECT 1') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mms_work_order' AND COLUMN_NAME = 'source_no');
PREPARE st1 FROM @s1; EXECUTE st1; DEALLOCATE PREPARE st1;

SET @s2 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mms_work_order` ADD INDEX `idx_mms_wo_source_no` (`source_no`)', 'SELECT 1') FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mms_work_order' AND INDEX_NAME = 'idx_mms_wo_source_no');
PREPARE st2 FROM @s2; EXECUTE st2; DEALLOCATE PREPARE st2;

-- 2. aps_work_order 增加回写列（同步生成的 mms 工单ID/编号）
SET @s3 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `aps_work_order` ADD COLUMN `mms_wo_id` BIGINT DEFAULT NULL COMMENT ''同步生成的生产管控工单ID（mms_work_order.work_order_id，未同步=NULL）'' AFTER `remark`', 'SELECT 1') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'aps_work_order' AND COLUMN_NAME = 'mms_wo_id');
PREPARE st3 FROM @s3; EXECUTE st3; DEALLOCATE PREPARE st3;

SET @s4 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `aps_work_order` ADD COLUMN `mms_wo_no` VARCHAR(50) DEFAULT NULL COMMENT ''同步生成的生产管控工单号'' AFTER `mms_wo_id`', 'SELECT 1') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'aps_work_order' AND COLUMN_NAME = 'mms_wo_no');
PREPARE st4 FROM @s4; EXECUTE st4; DEALLOCATE PREPARE st4;

-- =====================================================================
-- 二、产能主数据种子（生产管控：产能单元/班组/班次）
-- =====================================================================
-- 1. 产能单元（两条产线 + 两台单设备，覆盖食品产线场景）
INSERT INTO mms_resource (resource_code, resource_name, resource_type, rate, rate_unit, batch_min, batch_max, efficiency, workshop_name, line_name, status, remark, del_flag, create_by, create_time)
SELECT t.code, t.name, t.type, t.rate, t.unit, t.bmin, t.bmax, t.eff, t.workshop, t.line, '1', '排产基础产能数据', '0', 'admin', NOW()
FROM (
  SELECT 'SCX-01' code, '软糖生产线' name, '1' type, 120.000 rate, '袋/小时' unit, 100.000 bmin, 5000.000 bmax, 1.00 eff, '一车间' workshop, '软糖线' line
  UNION ALL SELECT 'SCX-02', '烘焙生产线', '1', 80.000, '盒/小时', 50.000, 3000.000, 1.00, '二车间', '烘焙线'
  UNION ALL SELECT 'SB-001', '熬煮夹层锅1号', '0', 60.000, '袋/小时', 50.000, 800.000, 0.95, '一车间', '软糖线'
  UNION ALL SELECT 'SB-002', '烘焙炉1号', '0', 40.000, '盒/小时', 30.000, 600.000, 0.95, '二车间', '烘焙线'
) t
WHERE NOT EXISTS (SELECT 1 FROM mms_resource r WHERE r.resource_code = t.code AND r.del_flag='0');

-- 2. 班组（挂产线）
INSERT INTO mms_team (team_code, team_name, resource_id, leader, phone, member_count, status, del_flag, create_by, create_time, remark)
SELECT t.code, t.name, r.resource_id, t.leader, t.phone, t.cnt, '1', '0', 'admin', NOW(), '排产基础班组数据'
FROM (
  SELECT 'BZ-01' code, '软糖甲班' name, '张班长' leader, '13800000001' phone, 8 cnt
  UNION ALL SELECT 'BZ-02', '软糖乙班', '李班长', '13800000002', 7
  UNION ALL SELECT 'BZ-03', '烘焙甲班', '王班长', '13800000003', 9
  UNION ALL SELECT 'BZ-04', '烘焙乙班', '刘班长', '13800000004', 8
) t JOIN mms_resource r ON r.resource_code = CASE t.code WHEN 'BZ-01' THEN 'SCX-01' WHEN 'BZ-02' THEN 'SCX-01' WHEN 'BZ-03' THEN 'SCX-02' ELSE 'SCX-02' END
WHERE r.del_flag='0' AND NOT EXISTS (SELECT 1 FROM mms_team x WHERE x.team_code = t.code AND x.del_flag='0');

-- 3. 班次（两班倒）
INSERT INTO mms_shift (shift_code, shift_name, start_time, end_time, rest_minutes, avail_hours, status, remark, del_flag, create_by, create_time)
SELECT t.code, t.name, t.st, t.et, t.rest, t.ah, '1', '排产基础班次数据', '0', 'admin', NOW()
FROM (
  SELECT 'BC-01' code, '白班' name, '08:00' st, '20:00' et, 60 rest, 11.00 ah
  UNION ALL SELECT 'BC-02', '夜班', '20:00', '08:00', 60, 11.00
) t
WHERE NOT EXISTS (SELECT 1 FROM mms_shift s WHERE s.shift_code = t.code AND s.del_flag='0');

-- =====================================================================
-- 三、自检
-- =====================================================================
SELECT 'MMS_SYNC_COLUMNS' AS check_item,
 CASE WHEN EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mms_work_order' AND COLUMN_NAME='source_no')
   AND EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='aps_work_order' AND COLUMN_NAME='mms_wo_id')
   THEN 'PASS' ELSE 'FAIL' END AS check_result
UNION ALL
SELECT 'CAPACITY_SEED', CASE WHEN (SELECT COUNT(*) FROM mms_resource WHERE del_flag='0') >= 4
   AND (SELECT COUNT(*) FROM mms_team WHERE del_flag='0') >= 4
   AND (SELECT COUNT(*) FROM mms_shift WHERE del_flag='0') >= 2
   THEN 'PASS' ELSE 'FAIL' END;
