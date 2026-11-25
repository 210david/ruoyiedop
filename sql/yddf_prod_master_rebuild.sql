-- ============================================================================
-- 云淀淀粉生产基础主数据重建（第二段）：车间/产线/工位/班次/工序/资源/质检车间
-- 清除传丰机加工残留（机加工车间、CNC 线、数控工序等），按淀粉厂实际工艺布局重建
-- ============================================================================

-- G1. 车间（挂 F001 宣威厂区）
DELETE FROM mms_workshop;
INSERT INTO mms_workshop (workshop_id, workshop_code, workshop_name, factory_id, leader_user_id, status, del_flag, create_by, create_time, remark) VALUES
 (1,'W01','制粉车间',1,NULL,'0','0','admin',NOW(),'清洗-破碎-分离-精制-脱水-干燥 主流程'),
 (2,'W02','包装车间',1,NULL,'0','0','admin',NOW(),'自动包装机+码垛机械手（2025年自动化改造）'),
 (3,'W03','动力房',1,NULL,'0','0','admin',NOW(),'空压机、配电'),
 (4,'W04','原料收储场',1,NULL,'0','0','admin',NOW(),'收购季鲜薯卸车、过磅、暂存');

-- G2. 产线
DELETE FROM mms_line;
INSERT INTO mms_line (line_id, line_code, line_name, workshop_id, line_type, cycle_time, status, del_flag, create_by, create_time, remark) VALUES
 (1,'L01','马铃薯/红薯淀粉制粉线',1,0,45,'0','0','admin',NOW(),'鲜薯→精制淀粉 主流程产线'),
 (2,'L02','自动包装线',2,0,3,'0','0','admin',NOW(),'25kg袋装 称重-封口-喷码-码垛');

-- G3. 工位
DELETE FROM mms_station;
INSERT INTO mms_station (station_id, station_code, station_name, line_id, station_type, status, del_flag, create_by, create_time) VALUES
 (1,'STA01','清洗除杂工位',1,'0','0','0','admin',NOW()),
 (2,'STA02','锉磨破碎工位',1,'0','0','0','admin',NOW()),
 (3,'STA03','纤维分离工位',1,'0','0','0','admin',NOW()),
 (4,'STA04','旋流精制工位',1,'0','0','0','admin',NOW()),
 (5,'STA05','真空脱水工位',1,'0','0','0','admin',NOW()),
 (6,'STA06','气流干燥工位',1,'0','0','0','admin',NOW()),
 (7,'STA07','称重灌装工位',2,'0','0','0','admin',NOW()),
 (8,'STA08','封口工位',2,'0','0','0','admin',NOW()),
 (9,'STA09','喷码工位',2,'0','0','0','admin',NOW()),
 (10,'STA10','码垛工位',2,'0','0','0','admin',NOW());

-- G4. 班次（淀粉厂连续生产两班制 + 行政班）
DELETE FROM mms_shift;
INSERT INTO mms_shift (shift_id, shift_code, shift_name, start_time, end_time, rest_minutes, avail_hours, status, del_flag, create_by, create_time, remark) VALUES
 (1,'SFT-YD-01','白班','08:00','20:00',60,11.00,'0','0','admin',NOW(),'主产线白班'),
 (2,'SFT-YD-02','夜班','20:00','08:00',60,11.00,'0','0','admin',NOW(),'主产线夜班（跨日）'),
 (3,'SFT-YD-03','行政班','08:30','17:30',60,8.00,'0','0','admin',NOW(),'管理/质检/采购/销售');

-- G5. 工序（淀粉加工工艺链，process_type：0=加工 2=检验 3=包装）
DELETE FROM mms_process;
INSERT INTO mms_process (process_id, process_code, process_name, process_type, status, del_flag, create_by, create_time, remark) VALUES
 (1,'PRC-YD-001','鲜薯收购验收',0,'0','0','admin',NOW(),'过磅、感官与淀粉含量抽检（对接无人值守称重）'),
 (2,'PRC-YD-002','清洗除杂',0,'0','0','admin',NOW(),'滚筒清洗，去泥沙石杂'),
 (3,'PRC-YD-003','锉磨破碎',0,'0','0','admin',NOW(),'鲜薯锉磨成薯浆'),
 (4,'PRC-YD-004','纤维分离',0,'0','0','admin',NOW(),'离心筛分离薯渣纤维'),
 (5,'PRC-YD-005','旋流精制',0,'0','0','admin',NOW(),'16级旋流浓缩精制淀粉乳'),
 (6,'PRC-YD-006','真空脱水',0,'0','0','admin',NOW(),'淀粉乳真空脱水成湿淀粉'),
 (7,'PRC-YD-007','气流干燥',0,'0','0','admin',NOW(),'干燥至水分≤18%'),
 (8,'PRC-YD-008','筛分磁选',0,'0','0','admin',NOW(),'成品筛分除磁除杂'),
 (9,'PRC-YD-009','过程检验',2,'0','0','admin',NOW(),'工序抽检：水分/白度/粘度'),
 (10,'PRC-YD-010','成品检验',2,'0','0','admin',NOW(),'出厂检测：GB/T 8887 指标'),
 (11,'PRC-YD-011','自动包装',3,'0','0','admin',NOW(),'25kg袋自动称重包装+喷码生产日期批次'),
 (12,'PRC-YD-012','码垛入库',3,'0','0','admin',NOW(),'机械手码垛、叉车转运入库');

-- G6. 生产资源（1=产线 0=设备）
DELETE FROM mms_resource;
INSERT INTO mms_resource (resource_id, resource_code, resource_name, resource_type, rate, rate_unit, efficiency, workshop_name, line_name, status, del_flag, create_by, create_time, remark) VALUES
 (1,'RES-YD-001','马铃薯/红薯淀粉制粉线',1,25.000,'t/h',85.00,'制粉车间','马铃薯/红薯淀粉制粉线','0','0','admin',NOW(),'日处理鲜薯约600吨（收购季两班）'),
 (2,'RES-YD-002','自动包装线',1,900.000,'bags/h',90.00,'包装车间','自动包装线','0','0','admin',NOW(),'25kg/袋 理论900袋/h');

-- G7. 质检车间树（QMS 用）：清空传丰软删测试，按淀粉厂重建
DELETE FROM qms_workshop;
INSERT INTO qms_workshop (workshop_id, parent_id, workshop_code, workshop_name, node_type, order_num, status, del_flag, create_by, create_time, remark) VALUES
 (1,0,'QWS001','制粉车间',1,1,'0','0','admin',NOW(),'工序检验区域'),
 (2,0,'QWS002','包装车间',1,2,'0','0','admin',NOW(),'成品检验区域'),
 (3,0,'QWS003','原料收储场',1,3,'0','0','admin',NOW(),'来料检验区域'),
 (4,1,'QL001','制粉线',2,1,'0','0','admin',NOW(),''),
 (5,2,'QL002','包装线',2,1,'0','0','admin',NOW(),''),
 (6,4,'QS001','精制工位检定点',3,1,'0','0','admin',NOW(),'淀粉乳浓度/白度抽检'),
 (7,4,'QS002','干燥工位检定点',3,2,'0','0','admin',NOW(),'水分在线抽检'),
 (8,5,'QS003','称重灌装检定点',3,1,'0','0','admin',NOW(),'净含量抽检'),
 (9,3,'QS004','过磅验收检定点',3,1,'0','0','admin',NOW(),'鲜薯淀粉含量抽样');

SELECT '=== 校验 ===' AS chk;
SELECT (SELECT COUNT(*) FROM mms_workshop) wk,(SELECT COUNT(*) FROM mms_line) ln,
       (SELECT COUNT(*) FROM mms_station) st,(SELECT COUNT(*) FROM mms_shift) sf,
       (SELECT COUNT(*) FROM mms_process) pc,(SELECT COUNT(*) FROM mms_resource) rs,
       (SELECT COUNT(*) FROM qms_workshop) qw;
