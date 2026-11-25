-- ============================================================================
-- 云淀淀粉主数据对齐脚本（依据《云南云淀淀粉有限公司数字化转型改造实施方案》）
-- 原则：只完善数据，不改动系统结构与功能
-- 依据要点：主营马铃薯淀粉、红薯淀粉 + 副产物马铃薯蛋白、膳食纤维；
--           设备管理为本次改造重点（产线 PLC / 包装设备 / 自动包装机械手 /
--           无人值守称重系统）；注册地：云南省曲靖市宣威市务德镇庶乐村委会
-- ============================================================================

-- ============================ A. 设备域重建 ============================

-- A1. 设备分类：清理测试分类，重命名机床体系为淀粉厂设备分类（保留 id/父子结构）
DELETE FROM dms_equipment_category WHERE category_id IN (23,24,26,31,32);
UPDATE dms_equipment_category SET category_name='制粉主流程设备' WHERE category_id=1;
UPDATE dms_equipment_category SET category_name='清洗除杂设备' WHERE category_id=2;
UPDATE dms_equipment_category SET category_name='破磨设备'       WHERE category_id=3;
UPDATE dms_equipment_category SET category_name='分离精制设备'   WHERE category_id=4;
UPDATE dms_equipment_category SET category_name='脱水干燥设备'   WHERE category_id=5;
UPDATE dms_equipment_category SET category_name='包装码垛设备'   WHERE category_id=6;
UPDATE dms_equipment_category SET category_name='动力设备'       WHERE category_id=7;
UPDATE dms_equipment_category SET category_name='空压机'         WHERE category_id=8;
UPDATE dms_equipment_category SET category_name='变压器'         WHERE category_id=9;
UPDATE dms_equipment_category SET category_name='发电机'         WHERE category_id=10;
UPDATE dms_equipment_category SET category_name='起重运输设备'   WHERE category_id=11;
UPDATE dms_equipment_category SET category_name='行车'           WHERE category_id=12;
UPDATE dms_equipment_category SET category_name='叉车'           WHERE category_id=13;
UPDATE dms_equipment_category SET category_name='输送设备'       WHERE category_id=14;
UPDATE dms_equipment_category SET category_name='称重计量设备'   WHERE category_id=15;
UPDATE dms_equipment_category SET category_name='无人值守称重系统' WHERE category_id=16;
UPDATE dms_equipment_category SET category_name='电子地磅'       WHERE category_id=17;
UPDATE dms_equipment_category SET category_name='检重秤'         WHERE category_id=18;
UPDATE dms_equipment_category SET category_name='检测仪器'       WHERE category_id=19;
UPDATE dms_equipment_category SET category_name='水分检测仪'     WHERE category_id=20;
UPDATE dms_equipment_category SET category_name='白度仪'         WHERE category_id=21;
UPDATE dms_equipment_category SET category_name='粘度仪'         WHERE category_id=22;

-- A2. 设备台账：清空传丰机床/测试设备，按实施方案重建淀粉厂设备
DELETE FROM dms_equipment;
INSERT INTO dms_equipment
 (equipment_id, equipment_code, equipment_name, asset_code, category_id, model, serial_number,
  manufacturer, supplier, purchase_date, install_date, original_value, dept_id, dept_name,
  install_location, equipment_status, equipment_level, warranty_date, status, del_flag,
  create_by, create_time, remark) VALUES
 (1,'SB001','马铃薯清洗滚筒机','ZC-2025-001',2,'QXJ-3000','YD-QXJ-2025-001','曲靖农业机械厂','曲靖农业机械厂','2024-06-10','2024-07-01',380000,200,'生产部','制粉车间原料工段','0','A','2027-07-01','0','0','admin',NOW(),'原料清洗除杂，处理量30t/h'),
 (2,'SB002','锉磨机（破碎）','ZC-2025-002',3,'CM-2400','YD-CM-2025-001','荷兰艾维贝技术授权厂','昆明机电设备公司','2024-06-10','2024-07-01',860000,200,'生产部','制粉车间破碎工段','0','A','2027-07-01','0','0','admin',NOW(),'鲜薯破碎，配套PLC自控'),
 (3,'SB003','离心筛','ZC-2025-003',4,'LX-1200','YD-LX-2025-001','河南淀粉装备厂','河南淀粉装备厂','2024-06-15','2024-07-01',420000,200,'生产部','制粉车间分离工段','0','B','2027-07-01','0','0','admin',NOW(),'纤维分离'),
 (4,'SB004','旋流精制站','ZC-2025-004',4,'XLS-16级','YD-XLS-2025-001','河北旋流设备厂','河北旋流设备厂','2024-06-15','2024-07-01',1250000,200,'生产部','制粉车间精制工段','0','A','2027-07-01','0','0','admin',NOW(),'淀粉乳浓缩精制16级旋流'),
 (5,'SB005','真空脱水机','ZC-2025-005',5,'TZ-1500','YD-TZ-2025-001','郑州干燥设备厂','郑州干燥设备厂','2024-07-01','2024-07-20',680000,200,'生产部','制粉车间脱水工段','0','A','2027-07-20','0','0','admin',NOW(),'湿淀粉真空脱水'),
 (6,'SB006','气流干燥机','ZC-2025-006',5,'GZ-2000','YD-GZ-2025-001','郑州干燥设备厂','郑州干燥设备厂','2024-07-01','2024-07-20',750000,200,'生产部','制粉车间干燥工段','0','A','2027-07-20','0','0','admin',NOW(),'淀粉干燥至水分≤18%'),
 (7,'SB007','自动包装机','ZC-2025-007',6,'BZ-25K','YD-BZ-2025-001','山东包装机械集团','山东包装机械集团','2025-03-10','2025-04-01',520000,108,'仓储物流部','包装车间','0','A','2027-04-01','0','0','admin',NOW(),'2025年自动化改造项目，25kg袋装自动称重包装'),
 (8,'SB008','自动包装码垛机械手','ZC-2025-008',6,'JXSD-4轴','YD-JXS-2025-001','埃夫特智能装备','埃夫特智能装备','2025-03-10','2025-04-01',980000,108,'仓储物流部','包装车间码垛工位','0','A','2027-04-01','0','0','admin',NOW(),'2025年自动化改造项目，袋装码垛，配套采集网关接入设备管理模块'),
 (9,'SB009','主产线PLC控制系统','ZC-2024-009',1,'S7-1500','YD-PLC-2024-001','西门子','昆明工控代理','2024-05-20','2024-07-01',640000,200,'生产部','制粉车间主控室','0','A','2027-07-01','0','0','admin',NOW(),'产线全自动自控，经采集网关上传运行数据'),
 (10,'SB010','无人值守称重系统（地磅）','ZC-2023-010',16,'UW-80T','YD-DB-2023-001','云南衡器股份','云南衡器股份','2023-09-01','2023-09-20',260000,108,'仓储物流部','厂区大门原料通道','0','B','2026-09-20','0','0','admin',NOW(),'80吨地磅，原料车辆过磅数据经API同步采购管理模块'),
 (11,'SB011','螺杆空压机','ZC-2022-011',8,'LG-10m3','YD-KY-2022-001','开山空压机','开山空压机','2022-04-01','2022-04-15',96000,200,'生产部','动力房','0','B','2025-04-15','0','0','admin',NOW(),'气动阀门与包装线气源'),
 (12,'SB012','内燃叉车','ZC-2022-012',13,'CPCD-30','YD-CC-2022-001','合力叉车','合力叉车','2022-08-01','2022-08-10',118000,108,'仓储物流部','成品库','0','B','2025-08-10','0','0','admin',NOW(),'成品库转运码垛托盘'),
 (13,'SB013','快速水分测定仪','ZC-2024-013',20,'MB-90','YD-SF-2024-001','上海精科','上海精科','2024-09-01','2024-09-10',28000,101,'质检部','质检室','0','C','2027-09-10','0','0','admin',NOW(),'原料及成品水分快速检测'),
 (14,'SB014','白度仪','ZC-2024-014',21,'WSD-3A','YD-BD-2024-001','北京康光','北京康光','2024-09-01','2024-09-10',21000,101,'质检部','质检室','0','C','2027-09-10','0','0','admin',NOW(),'淀粉白度检测');

-- A3. 采集配置：清空传丰机床采集配置（新采集配置由网关联调阶段按新设备重建）
DELETE FROM dms_data_collection_config;

-- A4. 点巡检路线：清空测试路线，按淀粉厂重建
DELETE FROM dms_inspection_route;
INSERT INTO dms_inspection_route
 (route_id, route_name, route_code, dept_id, dept_name, cycle_type, cycle_value,
  equipment_ids, inspection_items, status, del_flag, create_by, create_time) VALUES
 (1,'制粉车间主产线日巡检','XJ-ZF-01',200,'生产部','0',1,'1,2,3,4,5,6,9',
  '设备运行声音/温度；轴承润滑；PLC报警记录；管道泄漏；蒸汽压力；电流负荷',0,'0','admin',NOW()),
 (2,'包装车间日巡检','XJ-BZ-01',108,'仓储物流部','0',1,'7,8',
  '包装机称重精度；封口质量；机械手运行轨迹；气源压力；急停按钮有效性',0,'0','admin',NOW()),
 (3,'动力与称重设备周巡检','XJ-DL-01',200,'生产部','1',7,'10,11,12',
  '地磅传感器零点漂移；空压机压力/油位；叉车车况；配电柜温度',0,'0','admin',NOW());

-- A5. 维保计划：清空传丰计划，按预防性维保机制重建
DELETE FROM dms_pm_plan;
INSERT INTO dms_pm_plan
 (plan_id, plan_name, equipment_id, category_id, trigger_type, cycle_value, cycle_unit,
  task_list, estimated_hours, advance_days, assignee_name, last_execute_time, next_execute_time,
  status, del_flag, create_by, create_time, remark) VALUES
 (1,'包装机械手月度保养',8,6,'0',1,'月',
  '清洁导轨并润滑；检查夹爪磨损；气路密封检查；伺服参数备份；限位开关测试',4,3,'孙鹏','2026-11-01 09:00:00','2026-12-01 09:00:00',0,'0','admin',NOW(),'重点设备：2025年自动化改造新增'),
 (2,'自动包装机月度保养',7,6,'0',1,'月',
  '称重传感器校验；封口条检查；下料蝶阀密封；除尘滤芯清理',3,3,'孙鹏','2026-11-01 10:00:00','2026-12-01 10:00:00',0,'0','admin',NOW(),''),
 (3,'主产线PLC与仪表季度点检',9,1,'0',3,'月',
  'PLC冗余切换测试；模拟量通道校准；UPS放电测试；控制柜除尘',6,5,'许智','2026-10-20 09:00:00','2027-01-20 09:00:00',0,'0','admin',NOW(),''),
 (4,'无人值守地磅年度检定校准',10,15,'0',12,'月',
  '四角偏载测试；传感器零点校准；防雷接地检测；计量检定证书更新',8,15,'周燕','2026-09-20 09:00:00','2027-09-20 09:00:00',0,'0','admin',NOW(),'计量强检项目'),
 (5,'气流干燥机季度保养',6,5,'0',3,'月',
  '换热器清理；风机轴承润滑；温度仪表校准；过滤网更换',5,5,'许智','2026-11-10 09:00:00','2027-02-10 09:00:00',0,'0','admin',NOW(),'');

-- A6. 备件台账：清空重建
DELETE FROM dms_spare_part;
INSERT INTO dms_spare_part
 (part_id, part_code, part_name, part_type, spec_model, unit, applicable_category,
  stock_min, stock_max, safety_stock, current_stock, storage_location, supplier, status, del_flag, create_by, create_time) VALUES
 (1,'BJ001','机械手夹爪垫块','易损件','JXSD-P25','块','包装码垛设备',10,40,10,26,'备件库A-01','埃夫特智能装备',0,'0','admin',NOW()),
 (2,'BJ002','包装机封口加热条','易损件','BZ-FK-700','条','包装码垛设备',4,20,4,8,'备件库A-02','山东包装机械集团',0,'0','admin',NOW()),
 (3,'BJ003','称重传感器','计量件','CZL-60t','只','称重计量设备',2,8,2,4,'备件库B-01','云南衡器股份',0,'0','admin',NOW()),
 (4,'BJ004','离心筛筛网','易损件','LX-120目','张','分离精制设备',6,24,6,15,'备件库B-02','河南淀粉装备厂',0,'0','admin',NOW()),
 (5,'BJ005','旋流管','易损件','XLS-D60','根','分离精制设备',10,40,10,32,'备件库B-03','河北旋流设备厂',0,'0','admin',NOW()),
 (6,'BJ006','输送皮带','易损件','SS-1000×4P','条','输送设备',2,10,2,3,'备件库C-01','曲靖橡胶制品厂',0,'0','admin',NOW()),
 (7,'BJ007','PLC数字量模块','电控件','S7-1500 DI32','块','动力设备',1,4,1,2,'备件库C-02','昆明工控代理',0,'0','admin',NOW()),
 (8,'BJ008','空压机机油滤芯','耗材','LG-10-OIL','只','动力设备',2,8,2,5,'备件库C-03','开山空压机',0,'0','admin',NOW()),
 (9,'BJ009','食品级润滑脂','耗材','NSF-H1 1kg','桶','制粉主流程设备',4,16,4,9,'备件库C-04','云南联创食品添加剂有限公司',0,'0','admin',NOW()),
 (10,'BJ010','地磅防雷模块','电控件','FLD-220','只','称重计量设备',1,4,1,2,'备件库B-04','云南衡器股份',0,'0','admin',NOW());

-- A7. 故障知识库：清空重建（沉淀淀粉厂典型故障处置方案）
DELETE FROM dms_repair_faq;
INSERT INTO dms_repair_faq
 (faq_id, question, answer, category_id, category_name, keywords, view_count, status, del_flag, create_by, create_time) VALUES
 (1,'包装机械手抓袋失败报警怎么办？','1)检查夹爪垫块磨损，磨损超2mm更换；2)检查负压吸附气路压力（应≥0.5MPa）；3)检查来袋光电检测开关；4)复位后单步试运行确认。故障代码E21多为气源不足，优先检查空压机。',
  6,'包装码垛设备','机械手,抓袋,气源,E21',15,'0','0','admin',NOW()),
 (2,'包装机称重超差（±50g以上）如何处理？','1)校准称重传感器零点与满量程；2)检查下料蝶阀关闭是否残留物料；3)检查传感器连接器受潮（车间湿度大时常见）；4)校准后连续试包10袋确认。',
  6,'包装码垛设备','包装机,称重,超差,校准',22,'0','0','admin',NOW()),
 (3,'无人值守地磅数据与实际不符？','1)检查磅体底部是否有异物卡阻；2)检查限位螺栓间隙；3)雨后易出现传感器受潮漂移，晾干后重新校准；4)严禁手动修改称重记录，须报计量管理员按规程处理。',
  15,'称重计量设备','地磅,称重,漂移',11,'0','0','admin',NOW()),
 (4,'气流干燥机出口水分偏高怎么排查？','1)检查进料螺旋电流是否超负荷（下料过大）；2)检查换热器蒸汽压力（应≥0.6MPa）；3)检查排湿风机皮带张紧；4)调整干燥温度至120±5℃后复测水分。',
  5,'脱水干燥设备','干燥,水分,温度',18,'0','0','admin',NOW()),
 (5,'PLC与采集网关通讯中断？','1)检查网关指示灯（PWR/LINK/DATA）；2)ping 网关IP确认网络通断；3)重启网关（断电30秒）；4)检查交换机端口；5)仍不通联系工控工程师检查ModbusTCP参数配置。',
  1,'制粉主流程设备','PLC,网关,通讯,Modbus',26,'0','0','admin',NOW()),
 (6,'旋流站压差异常升高？','1)多为旋流管内壁结垢或异物堵塞，逐级拆检冲洗；2)检查进料浓度（Be\'15~20°）；3)检查泵前过滤器；4)长期高压差运行会降低精制效果，须及时处理。',
  4,'分离精制设备','旋流站,压差,堵塞',9,'0','0','admin',NOW());

-- A8. 工厂与班组：清空传丰重建
DELETE FROM mms_factory;
INSERT INTO mms_factory (factory_id, factory_code, factory_name, address, status, del_flag, create_by, create_time, remark) VALUES
 (1,'F001','云南云淀淀粉有限公司·宣威厂区','云南省曲靖市宣威市务德镇庶乐村委会','0','0','admin',NOW(),'主厂区：制粉车间、包装车间、原料收储场、动力房、质检室');

DELETE FROM mms_team;
INSERT INTO mms_team (team_id, team_code, team_name, leader, phone, member_count, status, del_flag, create_by, create_time, remark) VALUES
 (1,'BZ001','制粉生产一班','许智','13800002001',12,'0','0','admin',NOW(),'白班 主产线'),
 (2,'BZ002','制粉生产二班','许智','13800002001',11,'0','0','admin',NOW(),'夜班 主产线'),
 (3,'BZ003','包装班','孙鹏','13800002007',8,'0','0','admin',NOW(),'包装机+机械手码垛'),
 (4,'BZ004','机修班','许智','13800002001',5,'0','0','admin',NOW(),'设备维修保养'),
 (5,'BZ005','质检班','吴梅','13800002008',4,'0','0','admin',NOW(),'来料/工序/成品检验'),
 (6,'BZ006','原料收购班','周燕','13800002006',6,'0','0','admin',NOW(),'收购季鲜薯过磅验收');

-- ============================ B. 物料对齐主营 ============================

-- B1. 物料：修正为马铃薯淀粉、红薯淀粉主营体系及真实市场价
UPDATE wms_material SET material_name='红薯（鲜薯）', spec_model='加工型 淀粉含量≥18%', cost_price=900 WHERE material_id=9001;
UPDATE wms_material SET material_name='马铃薯（鲜薯）', spec_model='加工型 淀粉含量≥15%', cost_price=1100 WHERE material_id=9002;
UPDATE wms_material SET material_name='红薯淀粉', spec_model='食用一级 25kg/袋', cost_price=108 WHERE material_id=9010;
UPDATE wms_material SET material_name='马铃薯淀粉', spec_model='食用优级 25kg/袋', cost_price=195 WHERE material_id=9011;
UPDATE wms_material SET material_name='变性淀粉 YDS-01', spec_model='乙酰化双淀粉 25kg/袋', cost_price=240 WHERE material_id=9012;
UPDATE wms_material SET material_name='马铃薯淀粉（吨袋）', spec_model='食用优级 1000kg/吨袋', cost_price=4320 WHERE material_id=9013;
UPDATE wms_material SET material_name='马铃薯蛋白（副产物）', spec_model='蛋白粉 蛋白含量≥80%', cost_price=9800 WHERE material_id=9014;

-- ============================ C. 采购/入库/库存对齐 ============================

-- C1. 供应商：玉米收储商 → 红薯购销合作社（方案：上游为马铃薯/红薯种植农户与合作社）
UPDATE wms_supplier SET supplier_name='会泽县金薯红薯购销专业合作社' WHERE supplier_id=9001;

-- C2. 采购单 CG202611250001：红薯鲜薯收储 950 吨 × 900 元 = 855,000（季节性收储备料）
UPDATE pms_purchase_order_detail SET qty=950, unit_price=900, amount=855000, received_qty=950 WHERE detail_id=9001;
UPDATE pms_purchase_order SET total_qty=950, supplier_name='会泽县金薯红薯购销专业合作社' WHERE order_id=9001;
UPDATE wms_inbound_order SET total_qty=950, total_amount=855000, remark='红薯鲜薯收储入原料库' WHERE order_id=9001;
UPDATE wms_inbound_order_detail SET plan_qty=950, received_qty=950, unit_price=900,
  batch_no='HS20261115-01', production_date='2026-11-15', expiry_date='2027-02-13' WHERE detail_id=9001;
UPDATE wms_inventory SET batch_no='HS20261115-01', production_date='2026-11-15', expiry_date='2027-02-13', qty=950
  WHERE inventory_id=9001;

-- C3. 生产入库 RK0003：按新成本价重算（红薯淀粉 8000袋×108 + 马铃薯淀粉 3000袋×195）
UPDATE wms_inbound_order_detail SET unit_price=108, expiry_date='2028-05-19' WHERE detail_id=9004;
UPDATE wms_inbound_order_detail SET unit_price=195, expiry_date='2028-05-19' WHERE detail_id=9005;
UPDATE wms_inbound_order SET total_amount=1449000, remark='生产完工入库：红薯淀粉+马铃薯淀粉' WHERE order_id=9003;
UPDATE wms_inventory SET expiry_date='2028-05-19' WHERE inventory_id IN (9004,9005);

-- ============================ D. 销售对齐 ============================

-- D1. SO202611250001 昆明云味食品（KA大客户首单）：红薯淀粉 2000袋×168=336,000（已发货）
UPDATE mk_order_item SET product_name='红薯淀粉', product_spec='食用一级 25kg/袋', unit_price=168, subtotal=336000 WHERE item_id=9001;
UPDATE mk_order SET order_amount=336000 WHERE order_id=9001;
UPDATE mk_shipment SET total_amount=336000 WHERE shipment_id=9001;

-- D2. SO202611250002 贵州山泉纸业（造纸大客户大宗单 待审批）：
--     红薯淀粉造纸级 5000袋×158 + 变性淀粉 YDS-01 1000袋×328 = 1,118,000
UPDATE mk_order_item SET product_name='红薯淀粉', product_spec='造纸级 25kg/袋', unit_price=158, subtotal=790000 WHERE item_id=9002;
UPDATE mk_order_item SET product_name='变性淀粉 YDS-01', product_spec='乙酰化双淀粉 25kg/袋', unit_price=328, subtotal=328000 WHERE item_id=9003;
UPDATE mk_order SET order_amount=1118000 WHERE order_id=9002;

-- ============================ E. 编码规则推进补正 ============================
-- 业务号未变化（采购/入库/销售/发货/出库单号沿用），无需推进 current_seq

SELECT '=== 校验 ===' AS chk;
SELECT (SELECT COUNT(*) FROM dms_equipment) eq_cnt,
       (SELECT COUNT(*) FROM dms_equipment_category) cat_cnt,
       (SELECT COUNT(*) FROM dms_inspection_route) route_cnt,
       (SELECT COUNT(*) FROM dms_pm_plan) pm_cnt,
       (SELECT COUNT(*) FROM dms_spare_part) part_cnt,
       (SELECT COUNT(*) FROM dms_repair_faq) faq_cnt,
       (SELECT COUNT(*) FROM mms_factory) fac_cnt,
       (SELECT COUNT(*) FROM mms_team) team_cnt;
SELECT order_no, order_amount FROM mk_order;
SELECT inventory_id, material_id, batch_no, qty FROM wms_inventory;
