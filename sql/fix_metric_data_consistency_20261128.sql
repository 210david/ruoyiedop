-- =====================================================================
-- 决策中心指标数据一致性修复（2026-11-28）
-- 目的：让 IModuleStatsProvider 各指标取到合理、口径一致的业务数据
--  1) WMS 出库明细与库存统一按「袋」计量（原为吨，导致周转率失真）
--  2) 补充 10 月完工工单，使 10 月人工成本占比可计算
--  3) 生成 2026-10 / 2026-11 工资条，支撑 HR_COST_RATIO
--  4) 补充 11 月生产异常单，支撑 MMS_EXCEPTION
-- =====================================================================
USE RUOYI_ZBSL;

-- ---------- 1. WMS 出库数量单位统一为袋（25kg/袋，1 吨 = 40 袋） ----------
UPDATE wms_outbound_order SET total_qty = 600.00 WHERE order_no = 'CK202611180001';
UPDATE wms_outbound_order SET total_qty = 400.00 WHERE order_no = 'CK202611210001';
UPDATE wms_outbound_order SET total_qty = 340.00 WHERE order_no = 'CK202611260002';

DELETE FROM wms_outbound_order_detail WHERE order_id IN (
  SELECT order_id FROM wms_outbound_order WHERE order_no IN ('CK202611180001','CK202611210001','CK202611260002'));

INSERT INTO wms_outbound_order_detail (order_id, material_id, batch_no, plan_qty, actual_qty, location_id, pick_qty, del_flag, create_by, create_time)
SELECT o.order_id, 9011, 'CP20261120-01', 600.00, 600.00, 9105, 600.00, '0', 'sunpeng', '2026-11-18 08:52:10'
FROM wms_outbound_order o WHERE o.order_no = 'CK202611180001';

INSERT INTO wms_outbound_order_detail (order_id, material_id, batch_no, plan_qty, actual_qty, location_id, pick_qty, del_flag, create_by, create_time)
SELECT o.order_id, 9010, 'CP20261120-01', 400.00, 400.00, 9104, 400.00, '0', 'zhouyan', '2026-11-21 13:32:22'
FROM wms_outbound_order o WHERE o.order_no = 'CK202611210001';

INSERT INTO wms_outbound_order_detail (order_id, material_id, batch_no, plan_qty, actual_qty, location_id, pick_qty, del_flag, create_by, create_time)
SELECT o.order_id, 9011, 'CP20261120-01', 340.00, 0.00, 9105, 0.00, '0', 'sunpeng', '2026-11-26 14:22:40'
FROM wms_outbound_order o WHERE o.order_no = 'CK202611260002';

-- ---------- 2. 补充 10 月完工工单（马铃薯淀粉 100 吨） ----------
DELETE FROM mms_work_order WHERE work_order_no = 'WO202610260001';
INSERT INTO mms_work_order (work_order_no, order_type, source_type, product_id, product_code, product_name, unit,
  plan_qty, resource_name, plan_start, plan_finish, actual_start, actual_finish, finished_qty, qualified_qty, defect_qty,
  priority, status, create_by, create_time, dept_id, remark)
VALUES ('WO202610260001','0','3',9011,'MAT0032','马铃薯淀粉','吨',
  100.000,'淀粉一号线','2026-10-26 08:00:00','2026-10-28 20:00:00','2026-10-26 08:20:00','2026-10-28 21:10:00',
  98.600,97.800,0.800,'1','3','yangzhiqiang','2026-10-25 16:40:00',200,'10月榨季试生产，出粉率11.9%');

-- ---------- 3. 工资条（2026-10 / 2026-11，共 45 人/月） ----------
DELETE FROM biz_hr_payslip WHERE `year_month` IN ('2026-10','2026-11');

INSERT INTO biz_hr_payslip (`year_month`, employee_id, employee_name, employee_no, org_id,
  basic_salary, position_salary, skill_allowance, seniority_pay, night_allowance, high_temp_allowance,
  hazard_allowance, meal_allowance, transport_allowance, full_attendance_bonus, piecework_pay, overtime_pay,
  performance_bonus, absence_deduction, other_add, other_deduct, gross_salary,
  social_insurance, house_fund, income_tax, other_deduction, net_salary,
  calc_status, pay_date, del_flag, create_by, create_time, remark)
SELECT '2026-11', e.employee_id, e.employee_name, e.employee_no, COALESCE(e.org_id, e.dept_id),
  3200.00, 1200.00, 200.00, 150.00, 0.00, 0.00, 0.00, 200.00, 100.00, 200.00, 0.00, 0.00,
  0.00, 0.00, 0.00, 0.00, 5250.00,
  480.00, 320.00, 0.00, 0.00, 4450.00,
  '1', '2026-11-25 10:00:00', '0', 'tangjie', '2026-11-25 09:40:00', '2026年11月工资（榨季满负荷生产）'
FROM biz_hr_employee e WHERE e.del_flag = '0' AND e.employee_status IN ('0','1');

INSERT INTO biz_hr_payslip (`year_month`, employee_id, employee_name, employee_no, org_id,
  basic_salary, position_salary, skill_allowance, seniority_pay, night_allowance, high_temp_allowance,
  hazard_allowance, meal_allowance, transport_allowance, full_attendance_bonus, piecework_pay, overtime_pay,
  performance_bonus, absence_deduction, other_add, other_deduct, gross_salary,
  social_insurance, house_fund, income_tax, other_deduction, net_salary,
  calc_status, pay_date, del_flag, create_by, create_time, remark)
SELECT '2026-10', e.employee_id, e.employee_name, e.employee_no, COALESCE(e.org_id, e.dept_id),
  3200.00, 1200.00, 200.00, 150.00, 0.00, 0.00, 0.00, 200.00, 100.00, 200.00, 0.00, 0.00,
  0.00, 0.00, 0.00, 0.00, 5250.00,
  480.00, 320.00, 0.00, 0.00, 4450.00,
  '1', '2026-10-25 10:00:00', '0', 'tangjie', '2026-10-25 09:30:00', '2026年10月工资'
FROM biz_hr_employee e WHERE e.del_flag = '0' AND e.employee_status IN ('0','1');

-- ---------- 4. 生产异常单 2 条（2026-11） ----------
DELETE FROM mms_abnormal WHERE abnormal_no IN ('YC202611190001','YC202611240001');
INSERT INTO mms_abnormal (abnormal_no, work_order_no, resource_name, product_code, product_name, unit,
  abnormal_type, severity, description, report_by, report_time,
  response_by, response_time, response_measure, impact_scope, handle_time, close_time,
  handle_result, handle_method, root_cause, preventive_measure, downtime_hours, need_pursuit,
  status, del_flag, create_by, create_time, dept_id, remark)
VALUES
('YC202611190001','WO202611170001','淀粉一号线','MAT0032','马铃薯淀粉','吨',
 '0','1','气流干燥机出口温度持续偏高，成品水分接近上限，需降速运行','sunpeng','2026-11-19 10:20:00',
 'zhouyan','2026-11-19 10:35:00','切换备用干燥机组，降低进料速度并加密水分抽检','淀粉一号线产能下降约20%，持续4小时',
 '2026-11-19 14:30:00','2026-11-19 16:00:00','散热器翅片积粉清理完成，温度恢复正常','1','散热器长期未清理导致换热效率下降',
 '纳入每班清粉点检，散热器周清理','4.00','0','2','0','sunpeng','2026-11-19 10:25:00',200,'关联维修单WX202611180001'),
('YC202611240001','WO202611200002','淀粉二号线','MAT0031','红薯淀粉','吨',
 '2','0','二号线离心筛筛下物含渣偏高，导致成品细度波动','zhouyan','2026-11-24 15:10:00',
 'zhouyan','2026-11-24 15:25:00','降低进料浓度，更换筛网并复检细度','影响约2小时产量，未产生不合格品',
 '2026-11-24 17:20:00','2026-11-24 18:00:00','更换80目筛网后细度合格','0','筛网磨损超期','筛网按运行小时数强制更换','2.00','0','2','0','zhouyan','2026-11-24 15:15:00',200,'');

-- ---------- 5. 校验 ----------
SELECT '出库明细袋数' t, SUM(actual_qty) v FROM wms_outbound_order_detail WHERE del_flag='0'
UNION ALL SELECT '11月工资总额', SUM(gross_salary) FROM biz_hr_payslip WHERE `year_month`='2026-11' AND del_flag='0'
UNION ALL SELECT '11月异常单数', COUNT(*) FROM mms_abnormal WHERE del_flag='0' AND DATE_FORMAT(report_time,'%Y-%m')='2026-11'
UNION ALL SELECT '完工工单数', COUNT(*) FROM mms_work_order WHERE del_flag='0' AND status='3';
