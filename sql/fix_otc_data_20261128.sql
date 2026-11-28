-- =====================================================================
-- 补充现金周期(OTC_CYCLE)支撑数据 + 修正 DMS_OEE 指标口径说明
-- =====================================================================
USE RUOYI_YDDF;

-- 10 月签约、11 月全额回清的预付款合同（用于 OTC_CYCLE 当月回清统计）
DELETE FROM mk_payment_plan WHERE contract_id IN (SELECT contract_id FROM mk_contract WHERE contract_no = 'HT202610280003');
DELETE FROM mk_contract WHERE contract_no = 'HT202610280003';

INSERT INTO mk_contract (contract_no, contract_name, contract_type, customer_id, contract_amount, sign_date,
  effective_date, expire_date, payment_method, contract_status, user_id, dept_id, create_by, create_time, remark)
VALUES ('HT202610280003', '昭通薯都食品马铃薯淀粉预付订单合同', '1', 9005, 250000.00, '2026-10-28',
  '2026-10-29', '2026-12-31', '1', '2', 201, 104, 'wangli', '2026-10-28 16:20:00',
  '小批量预付订单，货到前全额预付');

INSERT INTO mk_payment_plan (contract_id, order_id, customer_id, period_no, plan_amount, plan_date,
  actual_amount, actual_date, payment_status, payment_method, create_by, create_time, remark)
SELECT contract_id, NULL, customer_id, 1, 250000.00, '2026-11-05', 250000.00, '2026-11-06', '2', '2',
       'tangjie', '2026-10-28 16:25:00', '预付全款已回清（签约后 9 天）'
FROM mk_contract WHERE contract_no = 'HT202610280003';

-- DMS_OEE 计算归属类与口径说明修正
UPDATE bi_metric_dict
SET calc_ref = 'DmsStatsProvider',
    caliber_desc = '统计周期：当月｜口径：估算口径 = 可用率（日运行16小时假设，扣除故障停机）× 性能开动率(85%) × 良品率，按快照日期归月；接入实测采集后切换实测值'
WHERE metric_code = 'DMS_OEE';

-- 校验
SELECT c.contract_no, c.contract_amount, c.sign_date, p.actual_amount, p.actual_date, p.payment_status
FROM mk_contract c JOIN mk_payment_plan p ON p.contract_id = c.contract_id
WHERE c.contract_no = 'HT202610280003';
SELECT DATE_FORMAT(actual_date,'%Y-%m') ym, SUM(actual_amount) amt FROM mk_payment_plan GROUP BY ym ORDER BY ym;
