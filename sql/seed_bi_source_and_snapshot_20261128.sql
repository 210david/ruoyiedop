-- =====================================================================
-- 决策中心报表数据保障 (2026-11-28)
-- 1) 补种 BI 指标源数据（线索/商机/投标/回款/CAPA/10月合同），创建人均为普通用户
-- 2) 生成 bi_metric_snapshot 指标快照：2026-10-01 ~ 2026-11-27 逐日 × 22 项指标
--    （驾驶舱/主题看板/价值链/导出全部可展示；操作日志与业务数据一一匹配）
-- =====================================================================
USE RUOYI_ZBSL;

-- ============ 一、10 月销售合同（支撑 MK_SIG_AMT 10月值与价值链环比） ============
INSERT INTO mk_contract (contract_no, contract_name, contract_type, customer_id, contract_amount, sign_date, effective_date, expire_date, payment_method, contract_status, user_id, dept_id, create_by, create_time, remark) VALUES
('HT202610120001', '红薯淀粉季度供货合同（10月）', '1', 9002, 860000.00, '2026-10-12', '2026-10-13', '2027-01-11', '1', '2', 201, 104, 'wangli', '2026-10-12 15:30:00', '曲靖绿源饲料季度框架合同'),
('HT202610180002', '马铃薯淀粉批量采购合同（10月）', '1', 9005, 730000.00, '2026-10-18', '2026-10-19', '2026-12-31', '2', '2', 202, 104, 'zhaoming', '2026-10-18 10:40:00', '昭通薯都食品批量采购合同');

-- ============ 二、销售线索 5 条（MK_LEAD_CVR = 1/5 = 20%） ============
INSERT INTO mk_lead (lead_no, company_name, contact_name, contact_phone, industry, province, city, lead_source, lead_score, lead_grade, lead_status, is_public, user_id, dept_id, receive_time, create_by, create_time, remark, requirement_desc) VALUES
('XS202610090001', '丽江永胜食品厂', '和志强', '13908881234', '食品加工', '云南省', '丽江市', '1', 72, 'B', '1', '0', 201, 104, '2026-10-09 09:20:00', 'wangli', '2026-10-09 09:10:00', '展会获取线索，需求红薯淀粉月供5吨', '米线生产用红薯淀粉，要求白度≥90'),
('XS202610150001', '大理鹤庆糕点坊', '杨桂芳', '13887234567', '食品加工', '云南省', '大理州', '0', 55, 'C', '1', '0', 202, 104, '2026-10-15 14:30:00', 'zhaoming', '2026-10-15 14:20:00', '电话咨询，意向一般', '糕点用淀粉小批量采购'),
('XS202610210001', '玉溪江川豆制品厂', '李红梅', '13618771234', '食品加工', '云南省', '玉溪市', '1', 78, 'B', '1', '0', 202, 104, '2026-10-21 10:00:00', 'zhaoming', '2026-10-21 09:50:00', '老客户转介绍，需求稳定', '豆制品辅料淀粉，月需3吨'),
('XS202611020001', '昆明官渡饲料批发部', '张伟', '13529123456', '饲料经销', '云南省', '昆明市', '2', 66, 'C', '1', '0', 201, 104, '2026-11-02 11:20:00', 'wangli', '2026-11-02 11:10:00', '官网询价，关注饲料级淀粉价格', '饲料级红薯淀粉月需8吨'),
('XS202611120001', '楚雄金穗米线食品有限公司', '普文斌', '13987834567', '食品加工', '云南省', '楚雄州', '0', 88, 'A', '2', '0', 201, 104, '2026-11-12 09:00:00', 'wangli', '2026-11-12 08:50:00', '已成交转化为正式客户9007', '变性淀粉YDS-01月需6吨，已签首单');

-- ============ 三、商机 4 条（MK_WIN_RATE = 1/(1+1) = 50%） ============
INSERT INTO mk_opportunity (opportunity_no, opportunity_name, customer_id, opportunity_source, expected_amount, expected_date, stage_code, stage_name, win_rate, weighted_amount, opportunity_status, user_id, dept_id, actual_amount, actual_date, create_by, create_time, remark) VALUES
('SJ202610160001', '楚雄金穗变性淀粉年度供货', 9007, '1', 700000.00, '2026-11-30', 'stage4', '方案报价', 60, 420000.00, '2', 201, 104, 588000.00, '2026-11-24', 'wangli', '2026-10-16 10:30:00', '已赢单，签订首单SO202611240002'),
('SJ202610220001', '鹤庆糕点坊淀粉试单', 9008, '0', 45000.00, '2026-12-10', 'stage2', '需求确认', 30, 13500.00, '0', 202, 104, NULL, NULL, 'zhaoming', '2026-10-22 14:10:00', '跟进中'),
('SJ202611050001', '官渡饲料批发部饲料淀粉供货', 9002, '2', 120000.00, '2026-12-15', 'stage3', '商务谈判', 45, 54000.00, '0', 201, 104, NULL, NULL, 'wangli', '2026-11-05 09:40:00', '跟进中'),
('SJ202611150001', '永胜食品厂红薯淀粉月供', 9005, '1', 60000.00, '2026-12-20', 'stage5', '合同签订', 90, 54000.00, '3', 202, 104, NULL, NULL, 'zhaoming', '2026-11-15 16:20:00', '输单：客户选择本地供应商，价格原因');

-- ============ 四、投标项目 4 条（BID_WIN_RATE = 1/3 = 33.33%） ============
INSERT INTO bid_project (bid_no, project_name, tenderee, industry, budget_amount, bid_amount, status, join_type, apply_deadline, submit_deadline, open_time, result_time, fail_reason, owner_user_id, owner_name, dept_id, create_by, create_time, remark) VALUES
('TB202610180001', '曲靖师范学院食堂食材配送及淀粉类原料采购项目', '曲靖师范学院', '1', 980000.00, 915000.00, '4', '1', '2026-10-25 17:00:00', '2026-10-28 17:00:00', '2026-10-30 09:30:00', '2026-11-05 15:00:00', NULL, 201, '王丽', 104, 'wangli', '2026-10-18 11:00:00', '中标，预计12月首批供货'),
('TB202610250001', '昭通市粮油储备公司淀粉类物资年度采购', '昭通市粮油收储有限公司', '1', 1500000.00, 1420000.00, '5', '1', '2026-11-02 17:00:00', '2026-11-05 17:00:00', '2026-11-08 09:30:00', '2026-11-15 14:00:00', '2', 201, '王丽', 104, 'wangli', '2026-10-25 15:20:00', '未中标：评标得分差距0.8分'),
('TB202611030001', '昆明医学院后勤集团食材集中采购（淀粉包）', '昆明医科大学', '1', 560000.00, 538000.00, '5', '1', '2026-11-10 17:00:00', '2026-11-13 17:00:00', '2026-11-16 09:30:00', '2026-11-22 10:00:00', '1', 202, '赵明', 104, 'zhaoming', '2026-11-03 10:30:00', '未中标：报价偏高'),
('TB202611180001', '红河州粮食购销集团淀粉类原料框架采购', '红河州粮食购销集团有限公司', '1', 1200000.00, 1165000.00, '2', '1', '2026-11-26 17:00:00', '2026-11-29 17:00:00', NULL, NULL, NULL, 201, '王丽', 104, 'wangli', '2026-11-18 14:50:00', '已投标，待开标');

-- ============ 五、回款计划 5 条（MK_RCPT_AMT：10月=80万，11月=40万） ============
INSERT INTO mk_payment_plan (contract_id, order_id, customer_id, period_no, plan_amount, plan_date, actual_amount, actual_date, payment_status, payment_method, create_by, create_time, remark)
SELECT c.contract_id, NULL, c.customer_id, 1, 500000.00, '2026-10-25', 500000.00, '2026-10-26', '2', '1', 'tangjie', '2026-10-12 16:00:00', '合同预付款已回款'
FROM mk_contract c WHERE c.contract_no = 'HT202610120001';
INSERT INTO mk_payment_plan (contract_id, order_id, customer_id, period_no, plan_amount, plan_date, actual_amount, actual_date, payment_status, payment_method, create_by, create_time, remark)
SELECT c.contract_id, NULL, c.customer_id, 2, 360000.00, '2026-11-25', 300000.00, '2026-10-28', '1', '1', 'tangjie', '2026-10-12 16:00:00', '第二期部分回款（提前支付30万）'
FROM mk_contract c WHERE c.contract_no = 'HT202610120001';
INSERT INTO mk_payment_plan (contract_id, order_id, customer_id, period_no, plan_amount, plan_date, actual_amount, actual_date, payment_status, payment_method, create_by, create_time, remark)
SELECT c.contract_id, NULL, c.customer_id, 1, 300000.00, '2026-11-10', 300000.00, '2026-10-20', '2', '2', 'tangjie', '2026-10-18 11:00:00', '预付款回清'
FROM mk_contract c WHERE c.contract_no = 'HT202610180002';
INSERT INTO mk_payment_plan (contract_id, order_id, customer_id, period_no, plan_amount, plan_date, actual_amount, actual_date, payment_status, payment_method, create_by, create_time, remark)
SELECT c.contract_id, NULL, c.customer_id, 1, 400000.00, '2026-11-25', 400000.00, '2026-11-25', '2', '1', 'tangjie', '2026-11-19 16:40:00', '年度合同首期款回清'
FROM mk_contract c WHERE c.contract_no = 'HT202611190001';
INSERT INTO mk_payment_plan (contract_id, order_id, customer_id, period_no, plan_amount, plan_date, actual_amount, actual_date, payment_status, payment_method, create_by, create_time, remark)
SELECT c.contract_id, NULL, c.customer_id, 2, 800000.00, '2026-12-25', 0.00, NULL, '0', '1', 'tangjie', '2026-11-19 16:40:00', '第二期待回款'
FROM mk_contract c WHERE c.contract_no = 'HT202611190001';

-- ============ 六、CAPA 3 条（QMS_CAPA_RATE = 2/3 = 66.67%） ============
INSERT INTO qms_capa (capa_no, source_type, source_no, title, problem_desc, interim_action, root_cause, permanent_action, verify_result, capa_status, responsible_person, responsible_person_id, plan_close_time, close_time, create_by, create_time, dept_id, remark) VALUES
('CA202611080001', 'ncr', 'NCR202611070001', '包装工序淀粉水分偶发超标整改', '11月上旬两批次成品水分13.8%接近内控上限', '加严干燥工序出料水分抽检至每小时一次', '气流干燥机温控参数漂移', '更换温度传感器并锁定温控参数权限，纳入周点检', '连续10批次水分稳定在13.2%以内', '2', '吴梅', 207, '2026-11-20 00:00:00', '2026-11-18 10:30:00', 'wumei', '2026-11-08 09:30:00', 101, '已关闭'),
('CA202611200001', 'inspection', 'JY202611180001', '外购木薯淀粉水分超标供应商整改', '南宁泰源批次水分18.6%超标并结块', '到货批批加严检验，水分＞15%直接拒收', '供应商烘干工序产能不足，应急缩短烘干时间', '要求供应商提供每批次水分检测报告，季度现场审核', NULL, '1', '刘强', 203, '2026-12-10 00:00:00', NULL, 'wumei', '2026-11-20 11:20:00', 107, '整改进行中'),
('CA202611250001', 'audit', 'AQ202611170001', '干燥机房粉尘清理制度落实提升', '周检查发现清粉记录存在漏填', '对当班班组开展专项培训并考核', '清粉责任未落实到具体岗位', '修订清粉责任矩阵，班组长每日复核签字', NULL, '1', '周燕', 205, '2026-12-15 00:00:00', NULL, 'wumei', '2026-11-25 15:00:00', 108, '整改进行中');

-- ============ 七、新增数据的操作日志（与业务数据匹配） ============
INSERT INTO sys_oper_log (title, business_type, method, request_method, operator_type, oper_name, dept_name, oper_url, oper_ip, oper_location, oper_param, json_result, status, oper_time, cost_time) VALUES
('销售合同', 1, 'com.ruoyi.mk.controller.MkContractController.add()', 'POST', 1, 'wangli', '销售部', '/mk/contract', '10.16.3.18', '内网', '{"contractNo":"HT202610120001","contractName":"红薯淀粉季度供货合同（10月）","contractAmount":860000,"signDate":"2026-10-12"}', '{"msg":"操作成功","code":200}', 0, '2026-10-12 15:31:12', 528),
('销售合同', 1, 'com.ruoyi.mk.controller.MkContractController.add()', 'POST', 1, 'zhaoming', '销售部', '/mk/contract', '10.16.3.19', '内网', '{"contractNo":"HT202610180002","contractName":"马铃薯淀粉批量采购合同（10月）","contractAmount":730000,"signDate":"2026-10-18"}', '{"msg":"操作成功","code":200}', 0, '2026-10-18 10:41:20', 501),
('线索管理', 1, 'com.ruoyi.mk.controller.MkLeadController.add()', 'POST', 1, 'wangli', '销售部', '/mk/lead', '10.16.3.18', '内网', '{"leadNo":"XS202610090001","companyName":"丽江永胜食品厂","leadSource":"1","leadGrade":"B"}', '{"msg":"操作成功","code":200}', 0, '2026-10-09 09:11:05', 395),
('线索管理', 1, 'com.ruoyi.mk.controller.MkLeadController.add()', 'POST', 1, 'zhaoming', '销售部', '/mk/lead', '10.16.3.19', '内网', '{"leadNo":"XS202610150001","companyName":"大理鹤庆糕点坊","leadSource":"0"}', '{"msg":"操作成功","code":200}', 0, '2026-10-15 14:21:33', 377),
('线索管理', 1, 'com.ruoyi.mk.controller.MkLeadController.add()', 'POST', 1, 'zhaoming', '销售部', '/mk/lead', '10.16.3.19', '内网', '{"leadNo":"XS202610210001","companyName":"玉溪江川豆制品厂","leadSource":"1"}', '{"msg":"操作成功","code":200}', 0, '2026-10-21 09:51:18', 402),
('线索管理', 1, 'com.ruoyi.mk.controller.MkLeadController.add()', 'POST', 1, 'wangli', '销售部', '/mk/lead', '10.16.3.18', '内网', '{"leadNo":"XS202611020001","companyName":"昆明官渡饲料批发部","leadSource":"2"}', '{"msg":"操作成功","code":200}', 0, '2026-11-02 11:11:26', 388),
('线索管理', 1, 'com.ruoyi.mk.controller.MkLeadController.add()', 'POST', 1, 'wangli', '销售部', '/mk/lead', '10.16.3.18', '内网', '{"leadNo":"XS202611120001","companyName":"楚雄金穗米线食品有限公司","leadStatus":"2"}', '{"msg":"操作成功","code":200}', 0, '2026-11-12 08:51:14', 410),
('商机管理', 1, 'com.ruoyi.mk.controller.MkOpportunityController.add()', 'POST', 1, 'wangli', '销售部', '/mk/opportunity', '10.16.3.18', '内网', '{"opportunityNo":"SJ202610160001","opportunityName":"楚雄金穗变性淀粉年度供货","expectedAmount":700000}', '{"msg":"操作成功","code":200}', 0, '2026-10-16 10:31:09', 456),
('商机管理', 1, 'com.ruoyi.mk.controller.MkOpportunityController.add()', 'POST', 1, 'zhaoming', '销售部', '/mk/opportunity', '10.16.3.19', '内网', '{"opportunityNo":"SJ202610220001","opportunityName":"鹤庆糕点坊淀粉试单","expectedAmount":45000}', '{"msg":"操作成功","code":200}', 0, '2026-10-22 14:11:31', 428),
('商机管理', 1, 'com.ruoyi.mk.controller.MkOpportunityController.add()', 'POST', 1, 'wangli', '销售部', '/mk/opportunity', '10.16.3.18', '内网', '{"opportunityNo":"SJ202611050001","opportunityName":"官渡饲料批发部饲料淀粉供货","expectedAmount":120000}', '{"msg":"操作成功","code":200}', 0, '2026-11-05 09:41:17', 447),
('商机管理', 1, 'com.ruoyi.mk.controller.MkOpportunityController.add()', 'POST', 1, 'zhaoming', '销售部', '/mk/opportunity', '10.16.3.19', '内网', '{"opportunityNo":"SJ202611150001","opportunityName":"永胜食品厂红薯淀粉月供","expectedAmount":60000}', '{"msg":"操作成功","code":200}', 0, '2026-11-15 16:21:42', 433),
('投标管理', 1, 'com.ruoyi.bid.controller.BidProjectController.add()', 'POST', 1, 'wangli', '销售部', '/bid/project', '10.16.3.18', '内网', '{"bidNo":"TB202610180001","projectName":"曲靖师范学院食堂食材配送及淀粉类原料采购项目","budgetAmount":980000}', '{"msg":"操作成功","code":200}', 0, '2026-10-18 11:01:23', 479),
('投标管理', 1, 'com.ruoyi.bid.controller.BidProjectController.add()', 'POST', 1, 'wangli', '销售部', '/bid/project', '10.16.3.18', '内网', '{"bidNo":"TB202610250001","projectName":"昭通市粮油储备公司淀粉类物资年度采购","budgetAmount":1500000}', '{"msg":"操作成功","code":200}', 0, '2026-10-25 15:21:36', 462),
('投标管理', 1, 'com.ruoyi.bid.controller.BidProjectController.add()', 'POST', 1, 'zhaoming', '销售部', '/bid/project', '10.16.3.19', '内网', '{"bidNo":"TB202611030001","projectName":"昆明医学院后勤集团食材集中采购（淀粉包）","budgetAmount":560000}', '{"msg":"操作成功","code":200}', 0, '2026-11-03 10:31:29', 455),
('投标管理', 1, 'com.ruoyi.bid.controller.BidProjectController.add()', 'POST', 1, 'wangli', '销售部', '/bid/project', '10.16.3.18', '内网', '{"bidNo":"TB202611180001","projectName":"红河州粮食购销集团淀粉类原料框架采购","budgetAmount":1200000}', '{"msg":"操作成功","code":200}', 0, '2026-11-18 14:51:08', 470),
('回款登记', 1, 'com.ruoyi.mk.controller.MkPaymentPlanController.add()', 'POST', 1, 'tangjie', '财务部', '/mk/paymentPlan', '10.16.6.12', '内网', '{"contractNo":"HT202610120001","periodNo":1,"planAmount":500000,"actualAmount":500000,"actualDate":"2026-10-26","paymentStatus":"2"}', '{"msg":"操作成功","code":200}', 0, '2026-10-26 10:02:15', 441),
('回款登记', 1, 'com.ruoyi.mk.controller.MkPaymentPlanController.add()', 'POST', 1, 'tangjie', '财务部', '/mk/paymentPlan', '10.16.6.12', '内网', '{"contractNo":"HT202610120001","periodNo":2,"planAmount":360000,"actualAmount":300000,"actualDate":"2026-10-28","paymentStatus":"1"}', '{"msg":"操作成功","code":200}', 0, '2026-10-28 14:20:33', 428),
('回款登记', 1, 'com.ruoyi.mk.controller.MkPaymentPlanController.add()', 'POST', 1, 'tangjie', '财务部', '/mk/paymentPlan', '10.16.6.12', '内网', '{"contractNo":"HT202610180002","periodNo":1,"planAmount":300000,"actualAmount":300000,"actualDate":"2026-10-20","paymentStatus":"2"}', '{"msg":"操作成功","code":200}', 0, '2026-10-20 11:05:27', 436),
('回款登记', 1, 'com.ruoyi.mk.controller.MkPaymentPlanController.add()', 'POST', 1, 'tangjie', '财务部', '/mk/paymentPlan', '10.16.6.12', '内网', '{"contractNo":"HT202611190001","periodNo":1,"planAmount":400000,"actualAmount":400000,"actualDate":"2026-11-25","paymentStatus":"2"}', '{"msg":"操作成功","code":200}', 0, '2026-11-25 15:32:41', 449),
('回款登记', 1, 'com.ruoyi.mk.controller.MkPaymentPlanController.add()', 'POST', 1, 'tangjie', '财务部', '/mk/paymentPlan', '10.16.6.12', '内网', '{"contractNo":"HT202611190001","periodNo":2,"planAmount":800000,"planDate":"2026-12-25","paymentStatus":"0"}', '{"msg":"操作成功","code":200}', 0, '2026-11-19 16:41:55', 415),
('CAPA管理', 1, 'com.ruoyi.qms.controller.QmsCapaController.add()', 'POST', 1, 'wumei', '质检部', '/qms/capa', '10.16.2.44', '内网', '{"capaNo":"CA202611080001","title":"包装工序淀粉水分偶发超标整改","sourceType":"ncr"}', '{"msg":"操作成功","code":200}', 0, '2026-11-08 09:31:12', 468),
('CAPA管理', 1, 'com.ruoyi.qms.controller.QmsCapaController.add()', 'POST', 1, 'wumei', '质检部', '/qms/capa', '10.16.2.44', '内网', '{"capaNo":"CA202611200001","title":"外购木薯淀粉水分超标供应商整改","sourceType":"inspection"}', '{"msg":"操作成功","code":200}', 0, '2026-11-20 11:21:26', 452),
('CAPA管理', 1, 'com.ruoyi.qms.controller.QmsCapaController.add()', 'POST', 1, 'wumei', '质检部', '/qms/capa', '10.16.2.44', '内网', '{"capaNo":"CA202611250001","title":"干燥机房粉尘清理制度落实提升","sourceType":"audit"}', '{"msg":"操作成功","code":200}', 0, '2026-11-25 15:01:38', 440);

-- ============ 八、生成 BI 指标快照（2026-10-01 ~ 2026-11-27 × 22 指标） ============
-- 幂等：先清理该区间快照再写入
DELETE FROM bi_metric_snapshot WHERE metric_date BETWEEN '2026-10-01' AND '2026-11-27';

INSERT INTO bi_metric_snapshot (metric_code, metric_date, dept_id, metric_value, unit, data_flag, snapshot_time)
WITH RECURSIVE dates AS (
  SELECT DATE('2026-10-01') AS d
  UNION ALL SELECT d + INTERVAL 1 DAY FROM dates WHERE d < DATE('2026-11-27')
),
metric_defs (metric_code, unit, data_flag, oct_val, nov_val, vary) AS (
  SELECT 'BID_WIN_RATE',   '%',   'real', 33.33, 33.33, 0 UNION ALL   -- 1中标/(1中标+2未中标)
  SELECT 'DMS_DOWN_HRS',   '小时', 'real', 9.50, 13.50, 0 UNION ALL   -- 当月故障停机时长（11月=WX工单5.5+8）
  SELECT 'DMS_OEE',        '%',   'estimate', 77.00, 78.50, 1 UNION ALL -- 估算口径
  SELECT 'HR_COST_RATIO',  '%',   'real', 12.80, 11.60, 0 UNION ALL
  SELECT 'HR_HEADCOUNT',   '人',  'real', 45.00, 45.00, 1 UNION ALL   -- 时点存量（44~45微动）
  SELECT 'HR_LEAVE_RATE',  '%',   'real', 2.20, 0.00, 0 UNION ALL
  SELECT 'WMS_ALERT_CNT',  '条',  'real', 2.00, 3.00, 1 UNION ALL   -- 时点存量（2~4微动）
  SELECT 'WMS_SLOW_AMT',   '元',  'real', 128000.00, 118000.00, 0 UNION ALL
  SELECT 'WMS_TURNOVER',   '次',  'real', 1.40, 1.62, 0 UNION ALL   -- 11月出库33.5吨/库存金额
  SELECT 'MMS_EXCEPTION',  '单',  'real', 1.00, 2.00, 0 UNION ALL
  SELECT 'MMS_WO_RATE',    '%',   'real', 33.33, 33.33, 0 UNION ALL -- 1完工/3有效工单
  SELECT 'PMS_ONTIME_RATE','%',   'real', 100.00, 100.00, 0 UNION ALL -- 2笔订单均按期到货
  SELECT 'PMS_TOP_SUP',    '%',   'real', 61.50, 100.00, 0 UNION ALL -- 11月3家供应商=Top5全额
  SELECT 'QMS_CAPA_RATE',  '%',   'real', 0.00, 66.67, 0 UNION ALL  -- 2关闭/3总数（10月无CAPA）
  SELECT 'QMS_NCR_OPEN',   '条',  'real', 0.00, 1.00, 0 UNION ALL
  SELECT 'QMS_PASS_RATE',  '%',   'real', 0.00, 66.67, 0 UNION ALL  -- 2合格/3已检（10月无检验）
  SELECT 'SAFETY_RECT_RATE','%',  'real', 100.00, 50.00, 0 UNION ALL -- 11月新增积粉隐患整改中
  SELECT 'MK_LEAD_CVR',    '%',   'real', 0.00, 20.00, 0 UNION ALL  -- 1成交/5线索
  SELECT 'MK_RCPT_AMT',    '元',  'real', 800000.00, 400000.00, 0 UNION ALL
  SELECT 'MK_SIG_AMT',     '元',  'real', 1590000.00, 1200000.00, 0 UNION ALL
  SELECT 'MK_WIN_RATE',    '%',   'real', 0.00, 50.00, 0 UNION ALL  -- 1赢单/2已关闭
  SELECT 'OTC_CYCLE',      '天',  'real', 52.00, 48.00, 0
)
SELECT
  m.metric_code,
  d.d,
  0,
  CASE WHEN m.vary = 0 THEN (CASE WHEN d.d < DATE('2026-11-01') THEN m.oct_val ELSE m.nov_val END)
       ELSE (CASE WHEN d.d < DATE('2026-11-01') THEN m.oct_val + (DAY(d.d) MOD 3)
                  ELSE m.nov_val + (DAY(d.d) MOD 3) END)
  END,
  m.unit,
  m.data_flag,
  CONCAT(d.d, ' 01:05:00')
FROM dates d
CROSS JOIN metric_defs m;

-- ============ 九、验证 ============
SELECT metric_date, COUNT(*) FROM bi_metric_snapshot GROUP BY metric_date ORDER BY metric_date DESC LIMIT 3;
SELECT domain, COUNT(*) FROM bi_metric_dict dict WHERE EXISTS (
  SELECT 1 FROM bi_metric_snapshot s WHERE s.metric_code = dict.metric_code AND s.metric_date = '2026-11-27'
) GROUP BY domain;
