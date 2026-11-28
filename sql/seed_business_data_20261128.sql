-- =====================================================================
-- 云南云淀淀粉数字化运营平台 - 业务模块测试数据补种 (2026-11-28)
-- 要求：
--   1. 数据日期随机分布在 2026-11-16 ~ 2026-11-28
--   2. 创建人均为普通用户（王丽/赵明/刘强/陈军/周燕/孙鹏/吴梅/唐洁/杨志强）
--   3. 操作日志(sys_oper_log)与业务数据一一匹配（操作人/时间一致）
--   4. 业务场景贴合马铃薯/红薯/木薯淀粉加工行业
-- =====================================================================
USE RUOYI_YDDF;

-- ============ 一、仓储管理 WMS ============
-- 鲜薯收购入库（原料库）、包装物入库、成品出库
INSERT INTO wms_inbound_order (order_no, order_type, supplier_id, warehouse_id, status, inbound_date, complete_date, total_qty, total_amount, create_by, create_time, remark) VALUES
('RK202611170001', '1', 9002, 9001, '3', '2026-11-17 09:20:00', '2026-11-17 15:40:00', 96.50, 62600.00, 'sunpeng', '2026-11-17 08:35:00', '昭通天驰马铃薯合作社鲜薯收购入库，含杂率3.2%'),
('RK202611190001', '1', 9001, 9001, '3', '2026-11-19 10:10:00', '2026-11-19 16:20:00', 58.20, 32000.00, 'sunpeng', '2026-11-19 09:05:00', '会泽金薯合作社红薯鲜薯入库，淀粉含量18.5%'),
('RK202611230001', '1', 9004, 9003, '3', '2026-11-23 14:00:00', '2026-11-23 15:30:00', 50000.00, 41500.00, 'sunpeng', '2026-11-23 13:20:00', '昆明鑫达包装编织袋50000条入库'),
('RK202611260001', '1', 9003, 9001, '2', '2026-11-26 11:30:00', NULL, 20.00, 72800.00, 'zhouyan', '2026-11-26 10:45:00', '南宁泰源木薯淀粉（外购原料）20吨，待上架');

INSERT INTO wms_outbound_order (order_no, order_type, warehouse_id, status, outbound_date, complete_date, total_qty, create_by, create_time, remark) VALUES
('CK202611180001', '1', 9004, '3', '2026-11-18 09:30:00', '2026-11-18 11:50:00', 15.00, 'sunpeng', '2026-11-18 08:50:00', '昆明云味食品马铃薯淀粉25kg袋装出库'),
('CK202611210001', '1', 9004, '3', '2026-11-21 14:00:00', '2026-11-21 16:10:00', 10.00, 'zhouyan', '2026-11-21 13:30:00', '曲靖绿源饲料红薯淀粉出库'),
('CK202611260002', '1', 9004, '1', '2026-11-26 15:00:00', NULL, 8.50, 'sunpeng', '2026-11-26 14:20:00', '昭通薯都食品马铃薯淀粉（吨袋）出库，待拣货');

-- ============ 二、设备管理 DMS ============
-- 淀粉生产线设备故障报修与PM保养
INSERT INTO dms_work_order (order_no, equipment_id, equipment_code, equipment_name, order_type, fault_description, reporter_id, reporter_name, report_time, priority, order_status, fault_cause, repair_measure, repair_cost, downtime_duration, complete_time, complete_remark, create_by, create_time, remark) VALUES
('WX202611180001', 6, 'SB006', '气流干燥机', '0', '干燥出口温度持续偏高（>85℃），淀粉水分超标风险', 206, '孙鹏', '2026-11-18 08:15:00', '1', '4', '散热器翅片积粉堵塞，热交换效率下降', '清理散热器翅片积粉，更换进口温度传感器，校准温控参数', 850.00, 5.50, '2026-11-18 14:00:00', '维修后出口温度恢复至72℃，产品水分合格', 'sunpeng', '2026-11-18 08:20:00', '榨季高峰期重点设备故障'),
('WX202611210001', 3, 'SB003', '离心筛', '0', '运行中异响明显，筛体振动幅度增大', 205, '周燕', '2026-11-21 10:30:00', '2', '5', '筛网固定螺栓松动，主轴承磨损', '紧固螺栓并更换主轴承（型号22218），动平衡校正', 2300.00, 8.00, '2026-11-21 19:30:00', '更换后运行平稳，振动值恢复正常范围', 'zhouyan', '2026-11-21 10:40:00', ''),
('PM202611240001', 5, 'SB005', '真空脱水机', '1', '月度预防性维护保养', 205, '周燕', '2026-11-24 09:00:00', '3', '4', NULL, '检查真空泵油位、更换滤芯、润滑链条、紧固电气接线', 600.00, 4.00, '2026-11-24 13:30:00', '保养完成，各项参数正常', 'zhouyan', '2026-11-24 08:50:00', '11月PM计划保养'),
('WX202611260001', 7, 'SB007', '自动包装机', '0', '包装封口温度异常波动，出现封口不严现象', 206, '孙鹏', '2026-11-26 15:40:00', '2', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'sunpeng', '2026-11-26 15:45:00', '处理中，已通知维修班');

INSERT INTO dms_inspection_task (task_no, route_name, plan_date, inspector_name, task_status, start_time, complete_time, abnormal_count, create_by, create_time, remark) VALUES
('XJ202611170001', '淀粉主产线日点检路线', '2026-11-17', '孙鹏', '2', '2026-11-17 07:30:00', '2026-11-17 08:20:00', 1, 'sunpeng', '2026-11-17 07:20:00', '发现气流干燥机温度异常并转维修工单'),
('XJ202611220001', '辅助设备周点检路线', '2026-11-22', '周燕', '2', '2026-11-22 08:00:00', '2026-11-22 09:10:00', 0, 'zhouyan', '2026-11-22 07:50:00', '空压机、叉车、地磅巡检正常'),
('XJ202611260002', '淀粉主产线日点检路线', '2026-11-27', '孙鹏', '0', NULL, NULL, 0, 'sunpeng', '2026-11-26 16:30:00', '次日日点检任务');

INSERT INTO dms_equipment_log (equipment_id, equipment_code, equipment_name, change_type, field_label, old_value, new_value, change_reason, operator_id, operator_name, create_time) VALUES
(6, 'SB006', '气流干燥机', 'repair', '设备状态', '运行中', '故障停机', '干燥出口温度偏高报修（WX202611180001）', 206, '孙鹏', '2026-11-18 08:20:00'),
(6, 'SB006', '气流干燥机', 'repair', '设备状态', '维修中', '运行中', '维修完成验收恢复运行', 206, '孙鹏', '2026-11-18 14:10:00'),
(3, 'SB003', '离心筛', 'repair', '设备状态', '运行中', '停机检修', '筛体异响振动（WX202611210001）', 205, '周燕', '2026-11-21 10:40:00');

-- ============ 三、营销管理 MK ============
INSERT INTO mk_customer (customer_id, customer_no, customer_name, customer_level, customer_source, industry, company_size, province, city, address, customer_status, first_contact_date, cooperation_date, total_amount, user_id, dept_id, create_by, create_time, remark, contact_phone) VALUES
(9007, 'KH202611180001', '楚雄金穗米线食品有限公司', '2', '1', '食品加工', '2', '云南省', '楚雄州', '楚雄市经济技术开发区云甸路88号', '0', '2026-11-15', '2026-11-18', 58800.00, 201, 104, 'wangli', '2026-11-18 10:20:00', '米线生产企业，月需马铃薯淀粉约10吨', '0878-312XXXX'),
(9008, 'KH202611220001', '保山百味佳商贸有限公司', '3', '2', '食品商贸', '1', '云南省', '保山市', '保山市隆阳区永昌街道兰城路132号', '0', '2026-11-20', '2026-11-22', 0.00, 202, 104, 'zhaoming', '2026-11-22 15:10:00', '食品原料经销商，首次合作试单', '0875-216XXXX');

INSERT INTO mk_order (order_no, customer_id, order_amount, order_status, deliver_time, finish_time, user_id, dept_id, create_by, create_time, audit_by, audit_time, audit_opinion, remark, settle_type) VALUES
('SO202611180001', 9001, 215000.00, '4', '2026-11-20 10:00:00', '2026-11-22 16:00:00', 202, 104, 'zhaoming', '2026-11-18 14:30:00', 'yangzhiqiang', '2026-11-18 17:10:00', '同意，按合同价执行', '昆明云味食品马铃薯淀粉25吨×8600元/吨，已全部发货签收', '1'),
('SO202611200001', 9002, 135000.00, '3', '2026-11-21 09:30:00', NULL, 201, 104, 'wangli', '2026-11-20 11:20:00', 'yangzhiqiang', '2026-11-20 14:05:00', '同意', '曲靖绿源饲料红薯淀粉18吨×7500元/吨，首批10吨已发', '1'),
('SO202611240002', 9007, 58800.00, '1', NULL, NULL, 202, 104, 'zhaoming', '2026-11-24 09:40:00', NULL, NULL, NULL, '楚雄金穗米线变性淀粉YDS-01 6吨×9800元/吨，首次订单待审核', '0');

INSERT INTO mk_contract (contract_no, contract_name, contract_type, customer_id, contract_amount, sign_date, effective_date, expire_date, payment_method, contract_status, user_id, dept_id, create_by, create_time, remark) VALUES
('HT202611190001', '2026榨季马铃薯淀粉年度购销合同', '1', 9001, 1200000.00, '2026-11-19', '2026-11-20', '2027-11-19', '1', '2', 201, 104, 'wangli', '2026-11-19 16:20:00', '年度框架合同，月度滚动下单，先款后货');

-- ============ 四、采购管理 PMS ============
INSERT INTO pms_purchase_request (request_no, title, status, priority, expect_date, purpose, total_amount, requester_id, requester_name, dept_id, dept_name, audit_by, audit_time, audit_opinion, create_by, create_time, remark) VALUES
('SQ202611160001', '编织袋50000条采购申请', '4', '1', '2026-11-22', '榨季淀粉包装用编织袋补库，现有库存不足一周用量', 40000.00, 204, '陈军', 107, '采购部', 'liuqiang', '2026-11-16 17:30:00', '同意，按合格供应商目录比价执行', 'chenjun', '2026-11-16 10:15:00', '已转采购订单CG202611210002'),
('SQ202611190002', '食品级磷酸盐500kg采购申请', '2', '0', '2026-11-26', '淀粉精制工序食品添加剂（符合GB1886），库存预警', 12000.00, 204, '陈军', 107, '采购部', 'liuqiang', '2026-11-19 16:10:00', '同意采购', 'chenjun', '2026-11-19 09:30:00', ''),
('SQ202611250003', 'PE内膜袋30000条采购申请', '1', '1', '2026-12-02', '25kg装淀粉内包装袋，配合编织袋使用', 15000.00, 203, '刘强', 107, '采购部', NULL, NULL, NULL, 'liuqiang', '2026-11-25 14:20:00', '待总经理审批');

INSERT INTO pms_purchase_order (order_no, request_id, request_no, supplier_id, supplier_name, warehouse_id, status, order_date, expect_delivery_date, actual_delivery_date, total_qty, total_amount, buyer_id, buyer_name, dept_id, dept_name, payment_method, payment_days, delivery_address, audit_by, audit_time, audit_opinion, create_by, create_time, remark) VALUES
('CG202611170001', NULL, NULL, 9002, '昭通天驰马铃薯种植合作社', 9001, '5', '2026-11-17', '2026-11-18', '2026-11-18', 100.00, 65000.00, 204, '陈军', 107, '采购部', '2', 30, '云南云淀淀粉有限公司原料库（过磅进场）', 'liuqiang', '2026-11-17 09:40:00', '同意', 'chenjun', '2026-11-17 08:30:00', '马铃薯鲜薯100吨×650元/吨，含杂率≤4%'),
('CG202611210002', NULL, 'SQ202611160001', 9004, '昆明鑫达包装制品有限公司', 9003, '3', '2026-11-21', '2026-11-23', '2026-11-23', 50000.00, 40000.00, 204, '陈军', 107, '采购部', '2', 30, '包装材料库', 'liuqiang', '2026-11-21 11:00:00', '同意', 'chenjun', '2026-11-21 10:10:00', '编织袋50000条×0.8元/条'),
('CG202611250004', NULL, NULL, 9003, '南宁泰源木薯淀粉有限公司', 9001, '1', '2026-11-25', '2026-11-28', NULL, 20.00, 72000.00, 203, '刘强', 107, '采购部', '1', 15, '原料库', NULL, NULL, NULL, 'liuqiang', '2026-11-25 15:30:00', '木薯淀粉（外购调配用）20吨×3600元/吨，待审批');

INSERT INTO pms_receive (receive_no, order_id, order_no, supplier_id, supplier_name, warehouse_id, status, receive_date, total_qty, qualified_qty, unqualified_qty, inspector_id, inspector_name, create_by, create_time, audit_by, audit_time, audit_opinion, remark) VALUES
('SH202611180001', NULL, 'CG202611170001', 9002, '昭通天驰马铃薯种植合作社', 9001, '3', '2026-11-18', 100.00, 100.00, 0.00, 207, '吴梅', 'sunpeng', '2026-11-18 09:10:00', 'liuqiang', '2026-11-18 11:30:00', '验收合格', '地磅净重100.2吨，扣除皮重及杂质后按100吨结算'),
('SH202611230002', NULL, 'CG202611210002', 9004, '昆明鑫达包装制品有限公司', 9003, '2', '2026-11-23', 50000.00, 49800.00, 200.00, 207, '吴梅', 'sunpeng', '2026-11-23 14:05:00', 'liuqiang', '2026-11-23 16:40:00', '验收合格，破损部分按比例扣款', '抽检发现200条印刷瑕疵/破袋，协商按单价折让处理');

-- ============ 五、质量管理 QMS ============
INSERT INTO qms_insp_task (task_no, task_type, material_id, material_code, material_name, supplier_id, supplier_name, batch_no, inspect_qty, sample_size, task_status, inspect_result, defect_level, inspector_id, inspector_name, inspect_time, judge_time, is_recheck, create_by, create_time, remark) VALUES
('JY202611180001', 'IQC', 9003, 'MAT0024', '木薯淀粉（外购）', 9003, '南宁泰源木薯淀粉有限公司', 'MY20261116-B2', 20.0000, 5, '2', '2', '2', 207, '吴梅', '2026-11-18 10:00:00', '2026-11-18 15:30:00', '0', 'wumei', '2026-11-18 09:00:00', '水分18.6%超标（标准≤15%），判不合格并登记NCR'),
('JY202611200001', 'FQC', 9011, 'MAT0032', '马铃薯淀粉', NULL, NULL, 'MD20261119-01', 25.0000, 8, '2', '1', NULL, 207, '吴梅', '2026-11-20 09:30:00', '2026-11-20 11:00:00', '0', 'wumei', '2026-11-20 09:00:00', '白度92.3、水分13.2%、粘度合格，判合格'),
('JY202611230001', 'IPQC', 9010, 'MAT0031', '红薯淀粉', NULL, NULL, 'HZ20261122-01', 15.0000, 5, '2', '1', NULL, 207, '吴梅', '2026-11-23 10:00:00', '2026-11-23 11:20:00', '0', 'wumei', '2026-11-23 09:10:00', '过程抽检：细度、灰分合格');

INSERT INTO qms_ncr (ncr_no, source_type, source_no, task_id, material_id, material_code, material_name, supplier_id, supplier_name, batch_no, defect_qty, defect_level, defect_desc, disposition, isolate_flag, isolate_area, ncr_status, discoverer_id, discoverer_name, discover_time, resp_dept_id, resp_dept_name, create_by, create_time, remark) VALUES
('NCR202611220001', 'inspection', 'JY202611180001', NULL, 9003, 'MAT0024', '木薯淀粉（外购）', 9003, '南宁泰源木薯淀粉有限公司', 'MY20261116-B2', 20.0000, '2', '进货检验水分18.6%，超出内控标准≤15%，部分结块', NULL, '1', '待检/不合格品库WH10-01', '2', 207, '吴梅', '2026-11-18 15:50:00', 107, '采购部', 'wumei', '2026-11-18 16:00:00', '已隔离存放，与供应商协商退换货处理中');

-- ============ 六、财务管理 FIN ============
INSERT INTO fin_expense (expense_no, expense_type, title, amount, expense_date, period, status, audit_by, audit_time, audit_remark, create_by, create_time, remark) VALUES
('FY202611190001', '差旅费', '销售部昭通鲜薯产区收购协调差旅', 2860.00, '2026-11-19', '202611', '1', 'tangjie', '2026-11-20 09:30:00', '票据齐全，同意报销', 'wangli', '2026-11-19 17:10:00', '昭通产区走访2天，协调鲜薯收购事宜'),
('FY202611220002', '招待费', '供应商年度合作洽谈业务招待', 1680.00, '2026-11-22', '202611', '0', NULL, NULL, NULL, 'liuqiang', '2026-11-22 18:20:00', '招待南宁泰源木薯淀粉供应商一行'),
('FY202611250003', '运输费', '成品淀粉发往曲靖绿源运费', 3200.00, '2026-11-25', '202611', '0', NULL, NULL, NULL, 'zhouyan', '2026-11-25 16:40:00', '10吨红薯淀粉专线运输费用');

INSERT INTO fin_voucher (voucher_no, voucher_date, period, voucher_type, source_module, source_type, source_id, rule_key, dept_id, user_id, total_amount, entry_count, status, create_by, create_time, remark) VALUES
('PZ202611200001', '2026-11-20', '202611', 'MANUAL', 'manual', 'manual', 0, 'manual', 106, 208, 2860.00, 2, 'DRAFT', 'tangjie', '2026-11-20 10:00:00', '销售部昭通差旅费报销凭证');

INSERT INTO fin_voucher_entry (voucher_id, line_no, period, dept_id, account_code, account_name, direction, amount, summary, create_by, create_time) VALUES
(LAST_INSERT_ID(), 1, '202611', 104, '6601', '销售费用-差旅费', 'DEBIT', 2860.00, '销售部昭通产区收购协调差旅费', 'tangjie', '2026-11-20 10:00:00'),
(LAST_INSERT_ID(), 2, '202611', NULL, '1001', '库存现金', 'CREDIT', 2860.00, '现金报销差旅费', 'tangjie', '2026-11-20 10:00:00');

-- ============ 七、人力资源管理 HR ============
INSERT INTO biz_hr_leave_request (leave_req_no, employee_id, employee_name, employee_no, leave_type, start_time, end_time, leave_days, reason, audit_status, audit_by, audit_time, audit_remark, create_by, create_time) VALUES
('QJ202611180001', 18, '王伟', 'EMP0110', '1', '2026-11-18 08:00:00', '2026-11-19 18:00:00', 2.0, '家中农忙，需回乡协助马铃薯采挖', '1', 'sunpeng', '2026-11-17 16:30:00', '情况属实，同意', 'wangwei', '2026-11-17 14:20:00'),
('QJ202611240002', 19, '刘洋', 'EMP0111', '3', '2026-11-26 08:00:00', '2026-11-27 18:00:00', 2.0, '年假休假', '0', NULL, NULL, NULL, 'liuyang', '2026-11-24 10:15:00');

INSERT INTO biz_hr_overtime (overtime_no, employee_id, employee_name, employee_no, overtime_date, overtime_type, start_time, end_time, overtime_hours, multiplier, compensation_type, reason, audit_status, audit_by, audit_time, audit_remark, create_by, create_time) VALUES
('JB202611200001', 20, '陈杰', 'EMP0112', '2026-11-21', '1', '2026-11-21 08:00:00', '2026-11-21 17:00:00', 8.0, 2.0, '1', '榨季鲜薯收购高峰，支援收购点过磅与入库工作', '1', 'sunpeng', '2026-11-22 09:00:00', '情况属实，同意调休', 'chenjie', '2026-11-21 18:30:00'),
('JB202611260002', 19, '刘洋', 'EMP0111', '2026-11-27', '1', '2026-11-27 14:00:00', '2026-11-27 18:00:00', 4.0, 1.5, '0', '成品淀粉发货装车支援', '0', NULL, NULL, NULL, 'liuyang', '2026-11-26 17:00:00');

-- ============ 八、协同办公 OA ============
INSERT INTO biz_oa_meeting (title, meeting_type, meeting_room, host_name, recorder, attendees, attendee_count, start_time, end_time, agenda, summary, status, create_by, create_time, remark) VALUES
('2026榨季马铃薯收购启动动员会', '1', '一号会议室', '杨志强', '王丽', '杨志强、王丽、刘强、周燕、吴梅及各收购点负责人', 18, '2026-11-16 09:00:00', '2026-11-16 11:20:00', '1.2026榨季收购计划与价格政策宣贯；2.各收购点产能安排；3.质量标准与扣杂要求', '会议明确榨季收购目标30万吨鲜薯，要求严控含杂率与淀粉含量抽检，11月20日前各收购点全部开秤。', '2', 'yangzhiqiang', '2026-11-16 08:30:00', '榨季启动会'),
('淀粉产品质量提升专题会', '2', '二号会议室', '吴梅', '唐洁', '吴梅、周燕、孙鹏、生产车间班组长', 12, '2026-11-20 14:30:00', '2026-11-20 16:40:00', '1.近期白度与水分指标波动分析；2.离心筛故障对质量的影响评估；3.改进措施', '要求加强干燥工序温度监控，离心筛维修后加密过程抽检频次至每2小时一次。', '2', 'wumei', '2026-11-20 14:00:00', ''),
('12月生产计划调度会', '1', '一号会议室', '杨志强', '王丽', '杨志强、周燕、刘强、销售部、生产部', 10, '2026-11-28 10:00:00', NULL, '1.12月产销平衡计划；2.木薯淀粉外购调配方案；3.设备年度检修计划', NULL, '0', 'yangzhiqiang', '2026-11-27 15:30:00', '待召开');

INSERT INTO biz_oa_notice (title, notice_type, priority, content, publish_dept, publisher, publish_time, expire_date, status, create_by, create_time) VALUES
('关于2026榨季鲜薯收购价格及收购点安排的通知', '0', '1', '2026榨季马铃薯收购于11月20日全面启动，收购价格为620-680元/吨（按淀粉含量分级计价），昭通、会泽各收购点过磅时间为每日07:00-19:00，请各合作社按排期有序交售。', '总经办', '杨志强', '2026-11-16 09:40:00', '2026-12-31', '0', 'yangzhiqiang', '2026-11-16 09:35:00'),
('关于加强淀粉生产车间粉尘治理的通知', '0', '1', '为防范粉尘爆炸风险，要求干燥包装工序严格执行每班清粉制度，除尘设备连续运行，违者按安全考核办法处理。', '质检部', '吴梅', '2026-11-21 11:30:00', '2026-12-21', '0', 'wumei', '2026-11-21 11:20:00'),
('关于成品库冬季防潮防冻管理要求', '0', '0', '近期昼夜温差大，成品库须保持通风除湿，淀粉堆垛离地离墙，每周记录温湿度并存档。', '仓储物流部', '周燕', '2026-11-24 16:00:00', '2026-12-31', '0', 'zhouyan', '2026-11-24 15:50:00');

-- ============ 九、生产管控 MMS ============
INSERT INTO mms_work_order (work_order_no, order_type, source_type, product_id, product_code, product_name, unit, plan_qty, route_id, resource_name, plan_start, plan_finish, actual_start, actual_finish, finished_qty, qualified_qty, defect_qty, priority, status, create_by, create_time, dept_id, remark) VALUES
('WO202611170001', '0', '3', 9011, 'MAT0032', '马铃薯淀粉', '吨', 120.000, NULL, '淀粉一号线', '2026-11-17 08:00:00', '2026-11-18 20:00:00', '2026-11-17 08:30:00', '2026-11-18 22:30:00', 118.500, 117.200, 1.300, '1', '3', 'yangzhiqiang', '2026-11-16 17:30:00', 200, '使用11月16-17日收购鲜薯，出粉率12.1%'),
('WO202611200002', '0', '3', 9010, 'MAT0031', '红薯淀粉', '吨', 80.000, NULL, '淀粉二号线', '2026-11-20 08:00:00', '2026-11-23 18:00:00', '2026-11-20 08:20:00', NULL, 32.000, 31.500, 0.500, '1', '2', 'yangzhiqiang', '2026-11-19 16:10:00', 200, '执行中，进度40%'),
('WO202611250003', '0', '3', 9013, 'MAT0034', '马铃薯淀粉（吨袋）', '吨', 20.000, NULL, '淀粉一号线', '2026-11-26 08:00:00', '2026-11-27 20:00:00', NULL, NULL, 0.000, 0.000, 0.000, '2', '1', 'yangzhiqiang', '2026-11-25 15:40:00', 200, '吨袋大包装订单，待领料');

INSERT INTO mms_demand (demand_no, demand_type, product_id, product_code, product_name, unit, demand_qty, require_date, priority, customer_id, customer_no, customer_name, status, create_by, create_time, dept_id, remark) VALUES
('DM202611160001', '0', 9011, 'MAT0032', '马铃薯淀粉', '吨', 60.000, '2026-11-30', '1', 9001, 'KH202611250001', '昆明云味食品有限公司', '1', 'zhaoming', '2026-11-16 10:40:00', 104, '客户12月配货需求，折算12月上半月计划'),
('DM202611210002', '0', 9010, 'MAT0031', '红薯淀粉', '吨', 30.000, '2026-12-05', '0', 9002, 'KH202611250002', '曲靖绿源饲料有限公司', '0', 'wangli', '2026-11-21 09:20:00', 104, '饲料级红薯淀粉补单需求');

-- ============ 十、安全生产 SAFETY ============
INSERT INTO biz_safety_hazard (hazard_code, hazard_desc, hazard_type, hazard_level, discover_person, discover_time, dept_name, rectify_req, rectify_deadline, hazard_status, rectify_desc, rectify_time, verify_person, verify_time, verify_result, verify_comment, create_by, create_time) VALUES
('YH202611180001', '气流干燥机房地面及设备表面积粉未及时清理，积粉厚度超标，存在粉尘爆炸隐患', '粉尘防爆', '2', '孙鹏', '2026-11-18 08:40:00', '生产部', '立即停机清粉，恢复每班清粉制度，除尘设备连续运行并做好记录', '2026-11-20', '6', '已组织当班全员清粉，修订清粉记录表并落实到班组，除尘系统检修后连续运行', '2026-11-19 16:00:00', '杨志强', '2026-11-19 17:30:00', '1', '整改到位，纳入日常考核', 'sunpeng', '2026-11-18 08:50:00'),
('YH202611230002', '叉车充电区电缆线路老化，插接头有过热痕迹', '用电安全', '3', '周燕', '2026-11-23 10:20:00', '仓储物流部', '更换老化电缆及插接头，规范充电区域电器线路敷设', '2026-11-27', '4', '维修班已完成线路更换，等待验收', '2026-11-26 15:00:00', NULL, NULL, NULL, NULL, 'zhouyan', '2026-11-23 10:30:00');

INSERT INTO biz_safety_inspection_task (task_code, task_type, task_name, plan_date, executor_name, task_status, inspect_result, hazard_count, inspect_time, create_by, create_time, remark) VALUES
('AQ202611170001', '综合检查', '生产区周综合安全检查', '2026-11-17', '周燕', '2', '1', 1, '2026-11-17 14:00:00', 'zhouyan', '2026-11-17 09:00:00', '发现干燥机房积粉隐患YH202611180001并挂牌督办'),
('AQ202611240002', '专项检查', '仓储区消防与用电专项检查', '2026-11-26', '孙鹏', '0', NULL, 0, NULL, 'sunpeng', '2026-11-24 11:00:00', '重点检查叉车充电区整改情况');

-- =====================================================================
-- 操作日志（与上述业务数据一一匹配：操作人=创建人，时间=创建时间+数秒）
-- =====================================================================
INSERT INTO sys_oper_log (title, business_type, method, request_method, operator_type, oper_name, dept_name, oper_url, oper_ip, oper_location, oper_param, json_result, status, oper_time, cost_time) VALUES
-- WMS
('入库单', 1, 'com.ruoyi.wms.controller.WmsInboundOrderController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/wms/inbound', '10.16.8.23', '内网', '{"orderNo":"RK202611170001","supplierId":9002,"warehouseId":9001,"totalQty":96.5,"totalAmount":62600,"remark":"昭通天驰马铃薯合作社鲜薯收购入库"}', '{"msg":"操作成功","code":200}', 0, '2026-11-17 08:36:12', 456),
('入库单', 1, 'com.ruoyi.wms.controller.WmsInboundOrderController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/wms/inbound', '10.16.8.23', '内网', '{"orderNo":"RK202611190001","supplierId":9001,"warehouseId":9001,"totalQty":58.2,"totalAmount":32000,"remark":"会泽金薯合作社红薯鲜薯入库"}', '{"msg":"操作成功","code":200}', 0, '2026-11-19 09:06:02', 388),
('入库单', 1, 'com.ruoyi.wms.controller.WmsInboundOrderController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/wms/inbound', '10.16.8.23', '内网', '{"orderNo":"RK202611230001","supplierId":9004,"warehouseId":9003,"totalQty":50000,"totalAmount":41500}', '{"msg":"操作成功","code":200}', 0, '2026-11-23 13:21:10', 421),
('入库单', 1, 'com.ruoyi.wms.controller.WmsInboundOrderController.add()', 'POST', 1, 'zhouyan', '仓储物流部', '/wms/inbound', '10.16.8.25', '内网', '{"orderNo":"RK202611260001","supplierId":9003,"warehouseId":9001,"totalQty":20,"totalAmount":72800}', '{"msg":"操作成功","code":200}', 0, '2026-11-26 10:46:05', 402),
('出库单', 1, 'com.ruoyi.wms.controller.WmsOutboundOrderController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/wms/outbound', '10.16.8.23', '内网', '{"orderNo":"CK202611180001","warehouseId":9004,"totalQty":15,"remark":"昆明云味食品马铃薯淀粉出库"}', '{"msg":"操作成功","code":200}', 0, '2026-11-18 08:51:08', 512),
('出库单', 1, 'com.ruoyi.wms.controller.WmsOutboundOrderController.add()', 'POST', 1, 'zhouyan', '仓储物流部', '/wms/outbound', '10.16.8.25', '内网', '{"orderNo":"CK202611210001","warehouseId":9004,"totalQty":10}', '{"msg":"操作成功","code":200}', 0, '2026-11-21 13:31:15', 366),
('出库单', 1, 'com.ruoyi.wms.controller.WmsOutboundOrderController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/wms/outbound', '10.16.8.23', '内网', '{"orderNo":"CK202611260002","warehouseId":9004,"totalQty":8.5}', '{"msg":"操作成功","code":200}', 0, '2026-11-26 14:21:30', 445),
-- DMS
('维修工单', 1, 'com.ruoyi.dms.controller.DmsWorkOrderController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/dms/workOrder', '10.16.8.23', '内网', '{"orderNo":"WX202611180001","equipmentCode":"SB006","orderType":"0","faultDescription":"干燥出口温度持续偏高","priority":"1"}', '{"msg":"操作成功","code":200}', 0, '2026-11-18 08:21:33', 389),
('维修工单', 1, 'com.ruoyi.dms.controller.DmsWorkOrderController.add()', 'POST', 1, 'zhouyan', '仓储物流部', '/dms/workOrder', '10.16.8.25', '内网', '{"orderNo":"WX202611210001","equipmentCode":"SB003","orderType":"0","faultDescription":"运行中异响明显，筛体振动增大"}', '{"msg":"操作成功","code":200}', 0, '2026-11-21 10:41:12', 401),
('维修工单', 1, 'com.ruoyi.dms.controller.DmsWorkOrderController.add()', 'POST', 1, 'zhouyan', '仓储物流部', '/dms/workOrder', '10.16.8.25', '内网', '{"orderNo":"PM202611240001","equipmentCode":"SB005","orderType":"1","faultDescription":"月度预防性维护保养"}', '{"msg":"操作成功","code":200}', 0, '2026-11-24 08:51:20', 357),
('维修工单', 1, 'com.ruoyi.dms.controller.DmsWorkOrderController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/dms/workOrder', '10.16.8.23', '内网', '{"orderNo":"WX202611260001","equipmentCode":"SB007","orderType":"0","faultDescription":"包装封口温度异常波动"}', '{"msg":"操作成功","code":200}', 0, '2026-11-26 15:46:22', 433),
('点检任务', 1, 'com.ruoyi.dms.controller.DmsInspectionTaskController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/dms/inspectionTask', '10.16.8.23', '内网', '{"taskNo":"XJ202611170001","routeName":"淀粉主产线日点检路线","planDate":"2026-11-17"}', '{"msg":"操作成功","code":200}', 0, '2026-11-17 07:21:08', 372),
('点检任务', 1, 'com.ruoyi.dms.controller.DmsInspectionTaskController.add()', 'POST', 1, 'zhouyan', '仓储物流部', '/dms/inspectionTask', '10.16.8.25', '内网', '{"taskNo":"XJ202611220001","routeName":"辅助设备周点检路线","planDate":"2026-11-22"}', '{"msg":"操作成功","code":200}', 0, '2026-11-22 07:51:14', 364),
('点检任务', 1, 'com.ruoyi.dms.controller.DmsInspectionTaskController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/dms/inspectionTask', '10.16.8.23', '内网', '{"taskNo":"XJ202611260002","routeName":"淀粉主产线日点检路线","planDate":"2026-11-27"}', '{"msg":"操作成功","code":200}', 0, '2026-11-26 16:31:40', 389),
-- MK
('客户管理', 1, 'com.ruoyi.mk.controller.MkCustomerController.add()', 'POST', 1, 'wangli', '销售部', '/mk/customer', '10.16.3.18', '内网', '{"customerNo":"KH202611180001","customerName":"楚雄金穗米线食品有限公司","customerLevel":"2","industry":"食品加工"}', '{"msg":"操作成功","code":200}', 0, '2026-11-18 10:21:16', 502),
('客户管理', 1, 'com.ruoyi.mk.controller.MkCustomerController.add()', 'POST', 1, 'zhaoming', '销售部', '/mk/customer', '10.16.3.19', '内网', '{"customerNo":"KH202611220001","customerName":"保山百味佳商贸有限公司","customerLevel":"3"}', '{"msg":"操作成功","code":200}', 0, '2026-11-22 15:11:09', 468),
('销售订单', 1, 'com.ruoyi.mk.controller.MkOrderController.add()', 'POST', 1, 'zhaoming', '销售部', '/mk/order', '10.16.3.19', '内网', '{"orderNo":"SO202611180001","customerId":9001,"orderAmount":215000,"settleType":"1"}', '{"msg":"操作成功","code":200}', 0, '2026-11-18 14:31:25', 533),
('销售订单', 1, 'com.ruoyi.mk.controller.MkOrderController.add()', 'POST', 1, 'wangli', '销售部', '/mk/order', '10.16.3.18', '内网', '{"orderNo":"SO202611200001","customerId":9002,"orderAmount":135000}', '{"msg":"操作成功","code":200}', 0, '2026-11-20 11:21:18', 487),
('销售订单', 1, 'com.ruoyi.mk.controller.MkOrderController.add()', 'POST', 1, 'zhaoming', '销售部', '/mk/order', '10.16.3.19', '内网', '{"orderNo":"SO202611240002","customerId":9007,"orderAmount":58800}', '{"msg":"操作成功","code":200}', 0, '2026-11-24 09:41:33', 510),
('销售合同', 1, 'com.ruoyi.mk.controller.MkContractController.add()', 'POST', 1, 'wangli', '销售部', '/mk/contract', '10.16.3.18', '内网', '{"contractNo":"HT202611190001","contractName":"2026榨季马铃薯淀粉年度购销合同","contractAmount":1200000,"signDate":"2026-11-19"}', '{"msg":"操作成功","code":200}', 0, '2026-11-19 16:21:42', 556),
-- PMS
('采购申请', 1, 'com.ruoyi.pms.controller.PmsPurchaseRequestController.add()', 'POST', 1, 'chenjun', '采购部', '/pms/request', '10.16.5.31', '内网', '{"requestNo":"SQ202611160001","title":"编织袋50000条采购申请","totalAmount":40000,"expectDate":"2026-11-22"}', '{"msg":"操作成功","code":200}', 0, '2026-11-16 10:16:20', 445),
('采购申请', 1, 'com.ruoyi.pms.controller.PmsPurchaseRequestController.add()', 'POST', 1, 'chenjun', '采购部', '/pms/request', '10.16.5.31', '内网', '{"requestNo":"SQ202611190002","title":"食品级磷酸盐500kg采购申请","totalAmount":12000}', '{"msg":"操作成功","code":200}', 0, '2026-11-19 09:31:12', 402),
('采购申请', 1, 'com.ruoyi.pms.controller.PmsPurchaseRequestController.add()', 'POST', 1, 'liuqiang', '采购部', '/pms/request', '10.16.5.30', '内网', '{"requestNo":"SQ202611250003","title":"PE内膜袋30000条采购申请","totalAmount":15000}', '{"msg":"操作成功","code":200}', 0, '2026-11-25 14:21:35', 438),
('采购订单', 1, 'com.ruoyi.pms.controller.PmsPurchaseOrderController.add()', 'POST', 1, 'chenjun', '采购部', '/pms/order', '10.16.5.31', '内网', '{"orderNo":"CG202611170001","supplierId":9002,"totalQty":100,"totalAmount":65000,"orderDate":"2026-11-17"}', '{"msg":"操作成功","code":200}', 0, '2026-11-17 08:31:26', 498),
('采购订单', 1, 'com.ruoyi.pms.controller.PmsPurchaseOrderController.add()', 'POST', 1, 'chenjun', '采购部', '/pms/order', '10.16.5.31', '内网', '{"orderNo":"CG202611210002","supplierId":9004,"totalQty":50000,"totalAmount":40000}', '{"msg":"操作成功","code":200}', 0, '2026-11-21 10:11:14', 452),
('采购订单', 1, 'com.ruoyi.pms.controller.PmsPurchaseOrderController.add()', 'POST', 1, 'liuqiang', '采购部', '/pms/order', '10.16.5.30', '内网', '{"orderNo":"CG202611250003","supplierId":9003,"totalQty":20,"totalAmount":72000}', '{"msg":"操作成功","code":200}', 0, '2026-11-25 15:31:47', 471),
('收货单', 1, 'com.ruoyi.pms.controller.PmsReceiveController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/pms/receive', '10.16.8.23', '内网', '{"receiveNo":"SH202611180001","orderNo":"CG202611170001","totalQty":100,"qualifiedQty":100,"unqualifiedQty":0}', '{"msg":"操作成功","code":200}', 0, '2026-11-18 09:11:19', 521),
('收货单', 1, 'com.ruoyi.pms.controller.PmsReceiveController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/pms/receive', '10.16.8.23', '内网', '{"receiveNo":"SH202611230002","orderNo":"CG202611210002","totalQty":50000,"qualifiedQty":49800,"unqualifiedQty":200}', '{"msg":"操作成功","code":200}', 0, '2026-11-23 14:06:28', 507),
-- QMS
('检验任务', 1, 'com.ruoyi.qms.controller.QmsInspTaskController.add()', 'POST', 1, 'wumei', '质检部', '/qms/inspTask', '10.16.2.44', '内网', '{"taskNo":"JY202611180001","taskType":"IQC","materialCode":"MAT0024","batchNo":"MY20261116-B2"}', '{"msg":"操作成功","code":200}', 0, '2026-11-18 09:01:15', 466),
('检验任务', 1, 'com.ruoyi.qms.controller.QmsInspTaskController.add()', 'POST', 1, 'wumei', '质检部', '/qms/inspTask', '10.16.2.44', '内网', '{"taskNo":"JY202611200001","taskType":"FQC","materialCode":"MAT0032","batchNo":"MD20261119-01"}', '{"msg":"操作成功","code":200}', 0, '2026-11-20 09:01:09', 438),
('检验任务', 1, 'com.ruoyi.qms.controller.QmsInspTaskController.add()', 'POST', 1, 'wumei', '质检部', '/qms/inspTask', '10.16.2.44', '内网', '{"taskNo":"JY202611230001","taskType":"IPQC","materialCode":"MAT0031","batchNo":"HZ20261122-01"}', '{"msg":"操作成功","code":200}', 0, '2026-11-23 09:11:21', 449),
('不合格品处理', 1, 'com.ruoyi.qms.controller.QmsNcrController.add()', 'POST', 1, 'wumei', '质检部', '/qms/ncr', '10.16.2.44', '内网', '{"ncrNo":"NCR202611220001","sourceType":"inspection","sourceNo":"JY202611180001","materialName":"木薯淀粉（外购）","defectQty":20,"defectLevel":"2"}', '{"msg":"操作成功","code":200}', 0, '2026-11-18 16:01:37', 517),
-- FIN
('费用管理', 1, 'com.ruoyi.fin.controller.FinExpenseController.add()', 'POST', 1, 'wangli', '销售部', '/fin/expense', '10.16.3.18', '内网', '{"expenseNo":"FY202611190001","expenseType":"差旅费","amount":2860,"expenseDate":"2026-11-19","title":"销售部昭通鲜薯产区收购协调差旅"}', '{"msg":"操作成功","code":200}', 0, '2026-11-19 17:11:23', 479),
('费用管理', 1, 'com.ruoyi.fin.controller.FinExpenseController.add()', 'POST', 1, 'liuqiang', '采购部', '/fin/expense', '10.16.5.30', '内网', '{"expenseNo":"FY202611220002","expenseType":"招待费","amount":1680,"expenseDate":"2026-11-22"}', '{"msg":"操作成功","code":200}', 0, '2026-11-22 18:21:16', 441),
('费用管理', 1, 'com.ruoyi.fin.controller.FinExpenseController.add()', 'POST', 1, 'zhouyan', '仓储物流部', '/fin/expense', '10.16.8.25', '内网', '{"expenseNo":"FY202611250003","expenseType":"运输费","amount":3200,"expenseDate":"2026-11-25"}', '{"msg":"操作成功","code":200}', 0, '2026-11-25 16:41:39', 456),
('凭证管理', 1, 'com.ruoyi.fin.controller.FinVoucherController.add()', 'POST', 1, 'tangjie', '财务部', '/fin/voucher', '10.16.6.12', '内网', '{"voucherNo":"PZ202611200001","voucherDate":"2026-11-20","period":"202611","totalAmount":2860,"entryCount":2}', '{"msg":"操作成功","code":200}', 0, '2026-11-20 10:01:11', 585),
-- HR
('请假申请', 1, 'com.ruoyi.hr.controller.HrLeaveRequestController.add()', 'POST', 1, 'wangwei', '生产部', '/hr/leaveRequest', '10.16.9.51', '内网', '{"leaveReqNo":"QJ202611180001","employeeName":"王伟","leaveType":"1","leaveDays":2,"reason":"家中农忙，需回乡协助马铃薯采挖"}', '{"msg":"操作成功","code":200}', 0, '2026-11-17 14:21:08', 395),
('请假申请', 1, 'com.ruoyi.hr.controller.HrLeaveRequestController.add()', 'POST', 1, 'liuyang', '生产部', '/hr/leaveRequest', '10.16.9.53', '内网', '{"leaveReqNo":"QJ202611240002","employeeName":"刘洋","leaveType":"3","leaveDays":2,"reason":"年假休假"}', '{"msg":"操作成功","code":200}', 0, '2026-11-24 10:16:12', 383),
('加班申请', 1, 'com.ruoyi.hr.controller.HrOvertimeController.add()', 'POST', 1, 'chenjie', '生产部', '/hr/overtime', '10.16.9.55', '内网', '{"overtimeNo":"JB202611200001","employeeName":"陈杰","overtimeDate":"2026-11-21","overtimeHours":8,"compensationType":"1"}', '{"msg":"操作成功","code":200}', 0, '2026-11-21 18:31:20', 401),
('加班申请', 1, 'com.ruoyi.hr.controller.HrOvertimeController.add()', 'POST', 1, 'liuyang', '生产部', '/hr/overtime', '10.16.9.53', '内网', '{"overtimeNo":"JB202611260002","employeeName":"刘洋","overtimeDate":"2026-11-27","overtimeHours":4,"compensationType":"0"}', '{"msg":"操作成功","code":200}', 0, '2026-11-26 17:01:15', 389),
-- OA
('会议管理', 1, 'com.ruoyi.oa.controller.OaMeetingController.add()', 'POST', 1, 'yangzhiqiang', '总经办', '/oa/meeting', '10.16.1.10', '内网', '{"title":"2026榨季马铃薯收购启动动员会","meetingRoom":"一号会议室","startTime":"2026-11-16 09:00:00","attendeeCount":18}', '{"msg":"操作成功","code":200}', 0, '2026-11-16 08:31:17', 428),
('会议管理', 1, 'com.ruoyi.oa.controller.OaMeetingController.add()', 'POST', 1, 'wumei', '质检部', '/oa/meeting', '10.16.2.44', '内网', '{"title":"淀粉产品质量提升专题会","meetingRoom":"二号会议室","startTime":"2026-11-20 14:30:00","attendeeCount":12}', '{"msg":"操作成功","code":200}', 0, '2026-11-20 14:01:14', 402),
('会议管理', 1, 'com.ruoyi.oa.controller.OaMeetingController.add()', 'POST', 1, 'yangzhiqiang', '总经办', '/oa/meeting', '10.16.1.10', '内网', '{"title":"12月生产计划调度会","meetingRoom":"一号会议室","startTime":"2026-11-28 10:00:00"}', '{"msg":"操作成功","code":200}', 0, '2026-11-27 15:31:45', 415),
('通知公告', 1, 'com.ruoyi.oa.controller.OaNoticeController.add()', 'POST', 1, 'yangzhiqiang', '总经办', '/oa/notice', '10.16.1.10', '内网', '{"title":"关于2026榨季鲜薯收购价格及收购点安排的通知","noticeType":"0","priority":"1"}', '{"msg":"操作成功","code":200}', 0, '2026-11-16 09:36:22', 447),
('通知公告', 1, 'com.ruoyi.oa.controller.OaNoticeController.add()', 'POST', 1, 'wumei', '质检部', '/oa/notice', '10.16.2.44', '内网', '{"title":"关于加强淀粉生产车间粉尘治理的通知","noticeType":"0","priority":"1"}', '{"msg":"操作成功","code":200}', 0, '2026-11-21 11:21:10', 423),
('通知公告', 1, 'com.ruoyi.oa.controller.OaNoticeController.add()', 'POST', 1, 'zhouyan', '仓储物流部', '/oa/notice', '10.16.8.25', '内网', '{"title":"关于成品库冬季防潮防冻管理要求","noticeType":"0","priority":"0"}', '{"msg":"操作成功","code":200}', 0, '2026-11-24 15:51:18', 412),
-- MMS
('生产工单', 1, 'com.ruoyi.mms.controller.MmsWorkOrderController.add()', 'POST', 1, 'yangzhiqiang', '总经办', '/mms/workOrder', '10.16.1.10', '内网', '{"workOrderNo":"WO202611170001","productCode":"MAT0032","productName":"马铃薯淀粉","planQty":120,"resourceName":"淀粉一号线","status":"3"}', '{"msg":"操作成功","code":200}', 0, '2026-11-16 17:31:31', 562),
('生产工单', 1, 'com.ruoyi.mms.controller.MmsWorkOrderController.add()', 'POST', 1, 'yangzhiqiang', '总经办', '/mms/workOrder', '10.16.1.10', '内网', '{"workOrderNo":"WO202611200002","productCode":"MAT0031","productName":"红薯淀粉","planQty":80,"resourceName":"淀粉二号线"}', '{"msg":"操作成功","code":200}', 0, '2026-11-19 16:11:24', 518),
('生产工单', 1, 'com.ruoyi.mms.controller.MmsWorkOrderController.add()', 'POST', 1, 'yangzhiqiang', '总经办', '/mms/workOrder', '10.16.1.10', '内网', '{"workOrderNo":"WO202611250003","productCode":"MAT0034","productName":"马铃薯淀粉（吨袋）","planQty":20}', '{"msg":"操作成功","code":200}', 0, '2026-11-25 15:41:52', 506),
('生产需求', 1, 'com.ruoyi.mms.controller.MmsDemandController.add()', 'POST', 1, 'zhaoming', '销售部', '/mms/demand', '10.16.3.19', '内网', '{"demandNo":"DM202611160001","productCode":"MAT0032","demandQty":60,"requireDate":"2026-11-30","customerName":"昆明云味食品有限公司"}', '{"msg":"操作成功","code":200}', 0, '2026-11-16 10:41:13', 467),
('生产需求', 1, 'com.ruoyi.mms.controller.MmsDemandController.add()', 'POST', 1, 'wangli', '销售部', '/mms/demand', '10.16.3.18', '内网', '{"demandNo":"DM202611210002","productCode":"MAT0031","demandQty":30,"requireDate":"2026-12-05","customerName":"曲靖绿源饲料有限公司"}', '{"msg":"操作成功","code":200}', 0, '2026-11-21 09:21:37', 455),
-- SAFETY
('隐患管理', 1, 'com.ruoyi.safety.controller.SafetyHazardController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/safety/hazard', '10.16.8.23', '内网', '{"hazardCode":"YH202611180001","hazardType":"粉尘防爆","hazardLevel":"2","hazardDesc":"干燥机房积粉未及时清理，存在粉尘爆炸隐患"}', '{"msg":"操作成功","code":200}', 0, '2026-11-18 08:51:26', 493),
('隐患管理', 1, 'com.ruoyi.safety.controller.SafetyHazardController.add()', 'POST', 1, 'zhouyan', '仓储物流部', '/safety/hazard', '10.16.8.25', '内网', '{"hazardCode":"YH202611230002","hazardType":"用电安全","hazardLevel":"3","hazardDesc":"叉车充电区电缆线路老化"}', '{"msg":"操作成功","code":200}', 0, '2026-11-23 10:31:19', 461),
('安全检查任务', 1, 'com.ruoyi.safety.controller.SafetyInspectionTaskController.add()', 'POST', 1, 'zhouyan', '仓储物流部', '/safety/inspectionTask', '10.16.8.25', '内网', '{"taskCode":"AQ202611170001","taskName":"生产区周综合安全检查","planDate":"2026-11-17","executorName":"周燕"}', '{"msg":"操作成功","code":200}', 0, '2026-11-17 09:01:24', 428),
('安全检查任务', 1, 'com.ruoyi.safety.controller.SafetyInspectionTaskController.add()', 'POST', 1, 'sunpeng', '仓储物流部', '/safety/inspectionTask', '10.16.8.23', '内网', '{"taskCode":"AQ202611240002","taskName":"仓储区消防与用电专项检查","planDate":"2026-11-26"}', '{"msg":"操作成功","code":200}', 0, '2026-11-24 11:01:36', 436);

-- 同步编号规则当前序号（避免后续取号冲突）
UPDATE mk_number_rule SET current_seq = 4, current_date_str = '20261125' WHERE rule_code = 'pms_purchase' AND current_date_str = '20261125';
