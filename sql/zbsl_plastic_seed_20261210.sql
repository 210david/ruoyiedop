-- =====================================================================
-- 中博塑料行业初始数据（生产管控 / 车间产线 / 生产执行）
-- 日期：2026-12-10
-- 范围：清理制粉/淀粉行业遗留数据，按宣威市中博塑料有限公司（PE/PPR/PVC-U 管材、农用地膜）初始化
-- 前置：sql/backup_plastic_cleanup_20261210.sql 为本次变更涉及表的完整备份，可随时回滚
-- 说明：所有 INSERT 均带 NOT EXISTS 幂等保护，可重复执行
-- =====================================================================

USE RUOYI_ZBSL;

-- ---------------------------------------------------------------
-- 1. 车间产线（QMS 检验节点树：车间/产线/检定点，页面「车间产线」）
-- ---------------------------------------------------------------
UPDATE qms_workshop SET workshop_name='挤出车间', remark='管材挤出工序检验区域', update_by='admin', update_time=NOW() WHERE workshop_id=1 AND workshop_code='QWS001';
UPDATE qms_workshop SET workshop_name='包装车间', remark='成品称重打包/放行检验区域', update_by='admin', update_time=NOW() WHERE workshop_id=2 AND workshop_code='QWS002';
UPDATE qms_workshop SET workshop_name='吹膜车间', remark='地膜吹膜工序检验区域', update_by='admin', update_time=NOW() WHERE workshop_id=3 AND workshop_code='QWS003';
UPDATE qms_workshop SET workshop_name='挤出一号线', parent_id=1, remark='PE/PPR 管材挤出产线', update_by='admin', update_time=NOW() WHERE workshop_id=4 AND workshop_code='QL001';
UPDATE qms_workshop SET workshop_name='挤出二号线', parent_id=1, remark='PVC-U 管材挤出产线', update_by='admin', update_time=NOW() WHERE workshop_id=5 AND workshop_code='QL002';
UPDATE qms_workshop SET workshop_name='挤出定径检定点', station_type='1', remark='外径/壁厚/不圆度在线抽检', update_by='admin', update_time=NOW() WHERE workshop_id=6 AND workshop_code='QS001';
UPDATE qms_workshop SET workshop_name='牵引切割检定点', station_type='1', remark='定长偏差/管口外观抽检', update_by='admin', update_time=NOW() WHERE workshop_id=7 AND workshop_code='QS002';
UPDATE qms_workshop SET workshop_name='称重打包检定点', station_type='1', remark='净含量抽检（25kg袋/吨包）', update_by='admin', update_time=NOW() WHERE workshop_id=8 AND workshop_code='QS003';
UPDATE qms_workshop SET workshop_name='吹膜厚度检定点', station_type='1', remark='膜厚/宽度在线抽检', update_by='admin', update_time=NOW() WHERE workshop_id=9 AND workshop_code='QS004';
UPDATE qms_workshop SET parent_id=10, update_by='admin', update_time=NOW() WHERE workshop_code='QS003' AND del_flag='0';
UPDATE qms_workshop SET parent_id=11, update_by='admin', update_time=NOW() WHERE workshop_code='QS004' AND del_flag='0';

INSERT INTO qms_workshop (workshop_id, parent_id, workshop_code, workshop_name, node_type, station_type, order_num, status, del_flag, create_by, create_time, remark)
SELECT 10, 2, 'QL003', '自动包装线', '2', NULL, 1, '0', '0', 'admin', NOW(), '称重打包/封口喷码/码垛'
WHERE NOT EXISTS (SELECT 1 FROM qms_workshop WHERE workshop_code='QL003' AND del_flag='0');
INSERT INTO qms_workshop (workshop_id, parent_id, workshop_code, workshop_name, node_type, station_type, order_num, status, del_flag, create_by, create_time, remark)
SELECT 11, 3, 'QL004', '吹膜一线', '2', NULL, 1, '0', '0', 'admin', NOW(), '农用地膜吹膜产线'
WHERE NOT EXISTS (SELECT 1 FROM qms_workshop WHERE workshop_code='QL004' AND del_flag='0');

-- ---------------------------------------------------------------
-- 2. 车间/产线/工位（生产管控-车间产线，MMS 侧）
-- ---------------------------------------------------------------
UPDATE mms_workshop SET workshop_name='挤出车间', remark='PE/PPR/PVC-U 管材挤出主车间', update_by='admin', update_time=NOW() WHERE workshop_id=1 AND workshop_code='W01';
UPDATE mms_workshop SET workshop_name='包装车间', remark='称重打包、封箱码垛、入库转运', update_by='admin', update_time=NOW() WHERE workshop_id=2 AND workshop_code='W02';
UPDATE mms_workshop SET workshop_name='动力房', remark='空压机、配电（公用工程）', update_by='admin', update_time=NOW() WHERE workshop_id=3 AND workshop_code='W03';
UPDATE mms_workshop SET workshop_name='吹膜车间', remark='农用地膜吹膜收卷车间', update_by='admin', update_time=NOW() WHERE workshop_id=4 AND workshop_code='W04';

UPDATE mms_line SET line_name='挤出一号线', workshop_id=1, cycle_time=45, remark='单螺杆挤出 PE/PPR 管材线', update_by='admin', update_time=NOW() WHERE line_id=1 AND line_code='L01';
UPDATE mms_line SET line_name='挤出二号线', workshop_id=1, cycle_time=45, remark='锥形双螺杆 PVC-U 管材线', update_by='admin', update_time=NOW() WHERE line_id=2 AND line_code='L02';

INSERT INTO mms_line (line_id, line_code, line_name, workshop_id, line_type, cycle_time, status, del_flag, create_by, create_time, remark)
SELECT 3, 'L03', '吹膜一线', 4, '0', 30, '0', '0', 'admin', NOW(), '农用地膜吹膜产线'
WHERE NOT EXISTS (SELECT 1 FROM mms_line WHERE line_code='L03' AND del_flag='0');
INSERT INTO mms_line (line_id, line_code, line_name, workshop_id, line_type, cycle_time, status, del_flag, create_by, create_time, remark)
SELECT 4, 'L04', '自动包装线', 2, '0', 3, '0', '0', 'admin', NOW(), '25kg袋装/吨包 称重打包线'
WHERE NOT EXISTS (SELECT 1 FROM mms_line WHERE line_code='L04' AND del_flag='0');

UPDATE mms_station SET station_name='上料混配工位', line_id=1, station_type='0', update_by='admin', update_time=NOW() WHERE station_id=1 AND station_code='STA01';
UPDATE mms_station SET station_name='挤出定径工位', line_id=1, station_type='0', update_by='admin', update_time=NOW() WHERE station_id=2 AND station_code='STA02';
UPDATE mms_station SET station_name='喷码印字工位', line_id=1, station_type='0', update_by='admin', update_time=NOW() WHERE station_id=3 AND station_code='STA03';
UPDATE mms_station SET station_name='牵引切割工位', line_id=1, station_type='0', update_by='admin', update_time=NOW() WHERE station_id=4 AND station_code='STA04';
UPDATE mms_station SET station_name='外观检验工位', line_id=1, station_type='1', update_by='admin', update_time=NOW() WHERE station_id=5 AND station_code='STA05';
UPDATE mms_station SET station_name='成品暂存工位', line_id=1, station_type='3', update_by='admin', update_time=NOW() WHERE station_id=6 AND station_code='STA06';
UPDATE mms_station SET station_name='上料混配工位', line_id=2, station_type='0', update_by='admin', update_time=NOW() WHERE station_id=7 AND station_code='STA07';
UPDATE mms_station SET station_name='挤出定径工位', line_id=2, station_type='0', update_by='admin', update_time=NOW() WHERE station_id=8 AND station_code='STA08';
UPDATE mms_station SET station_name='喷码印字工位', line_id=2, station_type='0', update_by='admin', update_time=NOW() WHERE station_id=9 AND station_code='STA09';
UPDATE mms_station SET station_name='牵引切割工位', line_id=2, station_type='0', update_by='admin', update_time=NOW() WHERE station_id=10 AND station_code='STA10';

INSERT INTO mms_station (station_id, station_code, station_name, line_id, station_type, status, del_flag, create_by, create_time, remark)
SELECT 11, 'STA11', '吹膜工位', 3, '0', '0', '0', 'admin', NOW(), '吹膜主机/风环温控'
WHERE NOT EXISTS (SELECT 1 FROM mms_station WHERE station_code='STA11' AND del_flag='0');
INSERT INTO mms_station (station_id, station_code, station_name, line_id, station_type, status, del_flag, create_by, create_time, remark)
SELECT 12, 'STA12', '收卷工位', 3, '0', '0', '0', 'admin', NOW(), '地膜收卷、张力控制'
WHERE NOT EXISTS (SELECT 1 FROM mms_station WHERE station_code='STA12' AND del_flag='0');
INSERT INTO mms_station (station_id, station_code, station_name, line_id, station_type, status, del_flag, create_by, create_time, remark)
SELECT 13, 'STA13', '称重打包工位', 4, '0', '0', '0', 'admin', NOW(), '净重称重、装袋封口（对接称重打标）'
WHERE NOT EXISTS (SELECT 1 FROM mms_station WHERE station_code='STA13' AND del_flag='0');
INSERT INTO mms_station (station_id, station_code, station_name, line_id, station_type, status, del_flag, create_by, create_time, remark)
SELECT 14, 'STA14', '封口喷码工位', 4, '0', '0', '0', 'admin', NOW(), '封口、喷生产日期/批次'
WHERE NOT EXISTS (SELECT 1 FROM mms_station WHERE station_code='STA14' AND del_flag='0');
INSERT INTO mms_station (station_id, station_code, station_name, line_id, station_type, status, del_flag, create_by, create_time, remark)
SELECT 15, 'STA15', '码垛工位', 4, '0', '0', '0', 'admin', NOW(), '码垛缠绕、叉车入库'
WHERE NOT EXISTS (SELECT 1 FROM mms_station WHERE station_code='STA15' AND del_flag='0');

-- ---------------------------------------------------------------
-- 3. 工序管理（生产管控-工序管理）
-- ---------------------------------------------------------------
UPDATE mms_process SET process_code='PRC-CB-001', process_name='上料混配', process_type='0', is_key_process='0', remark='树脂/稳定剂/填料按配比称重混料', update_by='admin', update_time=NOW() WHERE process_id=1 AND process_code='PRC-YD-001';
UPDATE mms_process SET process_code='PRC-CB-002', process_name='挤出定径', process_type='0', is_key_process='1', remark='单螺杆/锥形双螺杆挤出，真空定径冷却', update_by='admin', update_time=NOW() WHERE process_id=2 AND process_code='PRC-YD-002';
UPDATE mms_process SET process_code='PRC-CB-003', process_name='喷码印字', process_type='0', is_key_process='0', remark='喷印商标/规格/米数/生产日期', update_by='admin', update_time=NOW() WHERE process_id=3 AND process_code='PRC-YD-003';
UPDATE mms_process SET process_code='PRC-CB-004', process_name='牵引切割', process_type='0', is_key_process='0', remark='履带牵引、定长切割、翻管', update_by='admin', update_time=NOW() WHERE process_id=4 AND process_code='PRC-YD-004';
UPDATE mms_process SET process_code='PRC-CB-005', process_name='吹膜收卷', process_type='0', is_key_process='1', remark='吹膜、电晕处理、收卷（农用地膜）', update_by='admin', update_time=NOW() WHERE process_id=5 AND process_code='PRC-YD-005';
UPDATE mms_process SET process_code='PRC-CB-006', process_name='过程检验', process_type='2', is_key_process='0', remark='外观/壁厚/长度在线抽检', update_by='admin', update_time=NOW() WHERE process_id=6 AND process_code='PRC-YD-006';
UPDATE mms_process SET process_code='PRC-CB-007', process_name='成品检验', process_type='2', is_key_process='0', remark='静液压试验、熔指复验（GB/T 10002 / GB/T 18742）', update_by='admin', update_time=NOW() WHERE process_id=7 AND process_code='PRC-YD-007';
UPDATE mms_process SET process_code='PRC-CB-008', process_name='称重打包', process_type='3', is_key_process='0', remark='净重称重、装袋封口、贴合格证', update_by='admin', update_time=NOW() WHERE process_id=8 AND process_code='PRC-YD-008';
UPDATE mms_process SET process_code='PRC-CB-009', process_name='码垛入库', process_type='3', is_key_process='0', remark='码垛缠绕、叉车转运入库', update_by='admin', update_time=NOW() WHERE process_id=9 AND process_code='PRC-YD-009';
UPDATE mms_process SET process_code='PRC-CB-010', process_name='破碎回料', process_type='0', is_key_process='0', remark='不良品/边料破碎造粒回用（副产物再利用）', update_by='admin', update_time=NOW() WHERE process_id=10 AND process_code='PRC-YD-010';
UPDATE mms_process SET process_code='PRC-CB-011', process_name='吨包灌装', process_type='3', is_key_process='0', remark='地膜卷吨包称重灌装', update_by='admin', update_time=NOW() WHERE process_id=11 AND process_code='PRC-YD-011';
UPDATE mms_process SET process_code='PRC-CB-012', process_name='成品发运', process_type='3', is_key_process='0', remark='成品出库装车、随车单据', update_by='admin', update_time=NOW() WHERE process_id=12 AND process_code='PRC-YD-012';

-- ---------------------------------------------------------------
-- 4. 资源管理（产能单元，名称与工单「挤出一号线/挤出二号线」对齐）
-- ---------------------------------------------------------------
UPDATE mms_resource SET resource_code='RES-CB-001', resource_name='挤出一号线', rate=350, rate_unit='kg/h', efficiency=85, workshop_name='挤出车间', line_name='挤出一号线', remark='PE/PPR 管材挤出 ≈350kg/h', update_by='admin', update_time=NOW() WHERE resource_id=1 AND resource_code='RES-YD-001';
UPDATE mms_resource SET resource_code='RES-CB-002', resource_name='挤出二号线', rate=300, rate_unit='kg/h', efficiency=85, workshop_name='挤出车间', line_name='挤出二号线', remark='PVC-U 管材挤出 ≈300kg/h', update_by='admin', update_time=NOW() WHERE resource_id=2 AND resource_code='RES-YD-002';

INSERT INTO mms_resource (resource_id, resource_code, resource_name, resource_type, rate, rate_unit, efficiency, workshop_name, line_name, status, remark, del_flag, create_by, create_time)
SELECT 3, 'RES-CB-003', '吹膜一线', '1', 120, 'kg/h', 80, '吹膜车间', '吹膜一线', '0', '农用地膜吹膜 ≈120kg/h', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_resource WHERE resource_code='RES-CB-003' AND del_flag='0');
INSERT INTO mms_resource (resource_id, resource_code, resource_name, resource_type, rate, rate_unit, efficiency, workshop_name, line_name, status, remark, del_flag, create_by, create_time)
SELECT 4, 'RES-CB-004', '自动包装线', '1', 400, '包/h', 90, '包装车间', '自动包装线', '0', '25kg袋装/吨包 称重打包', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_resource WHERE resource_code='RES-CB-004' AND del_flag='0');

-- ---------------------------------------------------------------
-- 5. 班组管理（清理制粉/原料收购班组，按塑料车间重组）
-- ---------------------------------------------------------------
UPDATE mms_team SET team_name='挤出生产一班', remark='白班 挤出一号线', update_by='admin', update_time=NOW() WHERE team_id=1 AND team_code='BZ001';
UPDATE mms_team SET team_name='挤出生产二班', remark='夜班 挤出二号线', update_by='admin', update_time=NOW() WHERE team_id=2 AND team_code='BZ002';
UPDATE mms_team SET team_name='吹膜班', leader='周燕', remark='吹膜一线两班倒', update_by='admin', update_time=NOW() WHERE team_id=6 AND team_code='BZ006';

-- 班次管理：白班/夜班/行政班为通用班制，保留不动

-- ---------------------------------------------------------------
-- 6. 工艺路线（生产管控-工艺路线，关联工序）
-- ---------------------------------------------------------------
INSERT INTO mms_route (route_id, route_no, route_name, product_id, product_code, product_name, version, effective_date, expire_date, status, audit_by, audit_time, default_workshop, default_line, total_std_time, process_count, remark, del_flag, create_by, create_time)
SELECT 1, 'GY-CB-001', 'PE给水管 dn110 挤出工艺路线', 9010, 'MAT0031', 'PE给水管 dn110', '1.0', '2026-12-01', '2027-12-31', '2', 'admin', NOW(), '挤出车间', '挤出一号线', 3.30, 7, 'PE100 SDR11 给水管材标准工艺', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route WHERE route_no='GY-CB-001' AND del_flag='0');

INSERT INTO mms_route (route_id, route_no, route_name, product_id, product_code, product_name, version, effective_date, expire_date, status, audit_by, audit_time, default_workshop, default_line, total_std_time, process_count, remark, del_flag, create_by, create_time)
SELECT 2, 'GY-CB-002', 'PPR冷热水管 dn25 挤出工艺路线', 9011, 'MAT0032', 'PPR冷热水管 dn25', '1.0', '2026-12-01', '2027-12-31', '2', 'admin', NOW(), '挤出车间', '挤出一号线', 3.30, 7, 'PPR S2.5 冷热水管标准工艺', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route WHERE route_no='GY-CB-002' AND del_flag='0');

INSERT INTO mms_route (route_id, route_no, route_name, product_id, product_code, product_name, version, effective_date, expire_date, status, audit_by, audit_time, default_workshop, default_line, total_std_time, process_count, remark, del_flag, create_by, create_time)
SELECT 3, 'GY-CB-003', '农用地膜（吨包）吹膜工艺路线', 9013, 'MAT0034', '农用地膜（吨包）', '1.0', '2026-12-01', '2027-12-31', '2', 'admin', NOW(), '吹膜车间', '吹膜一线', 2.90, 5, '地膜收卷后吨包灌装', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route WHERE route_no='GY-CB-003' AND del_flag='0');

-- 路线工序明细：PE给水管
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 1, 1, 'PRC-CB-001', '上料混配', '0', '挤出车间', '挤出一号线', 10, 0.5, 0.2, '0', 1, '挤出一号线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=1 AND step_seq=10 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 1, 2, 'PRC-CB-002', '挤出定径', '0', '挤出车间', '挤出一号线', 20, 1.0, 0.5, '1', 1, '挤出一号线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=1 AND step_seq=20 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 1, 3, 'PRC-CB-003', '喷码印字', '0', '挤出车间', '挤出一号线', 30, 0.2, 0.1, '0', 1, '挤出一号线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=1 AND step_seq=30 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 1, 4, 'PRC-CB-004', '牵引切割', '0', '挤出车间', '挤出一号线', 40, 0.3, 0.1, '0', 1, '挤出一号线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=1 AND step_seq=40 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 1, 6, 'PRC-CB-006', '过程检验', '2', '挤出车间', '挤出一号线', 50, 0.5, 0.1, '0', NULL, NULL, '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=1 AND step_seq=50 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 1, 8, 'PRC-CB-008', '称重打包', '3', '包装车间', '自动包装线', 60, 0.5, 0.2, '0', 4, '自动包装线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=1 AND step_seq=60 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 1, 9, 'PRC-CB-009', '码垛入库', '3', '包装车间', '自动包装线', 70, 0.3, 0.1, '0', 4, '自动包装线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=1 AND step_seq=70 AND del_flag='0');

-- 路线工序明细：PPR冷热水管（与 PE 路线同序，挂在挤出一号线）
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 2, 1, 'PRC-CB-001', '上料混配', '0', '挤出车间', '挤出一号线', 10, 0.5, 0.2, '0', 1, '挤出一号线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=2 AND step_seq=10 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 2, 2, 'PRC-CB-002', '挤出定径', '0', '挤出车间', '挤出一号线', 20, 1.0, 0.5, '1', 1, '挤出一号线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=2 AND step_seq=20 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 2, 3, 'PRC-CB-003', '喷码印字', '0', '挤出车间', '挤出一号线', 30, 0.2, 0.1, '0', 1, '挤出一号线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=2 AND step_seq=30 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 2, 4, 'PRC-CB-004', '牵引切割', '0', '挤出车间', '挤出一号线', 40, 0.3, 0.1, '0', 1, '挤出一号线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=2 AND step_seq=40 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 2, 6, 'PRC-CB-006', '过程检验', '2', '挤出车间', '挤出一号线', 50, 0.5, 0.1, '0', NULL, NULL, '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=2 AND step_seq=50 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 2, 8, 'PRC-CB-008', '称重打包', '3', '包装车间', '自动包装线', 60, 0.5, 0.2, '0', 4, '自动包装线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=2 AND step_seq=60 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 2, 9, 'PRC-CB-009', '码垛入库', '3', '包装车间', '自动包装线', 70, 0.3, 0.1, '0', 4, '自动包装线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=2 AND step_seq=70 AND del_flag='0');

-- 路线工序明细：农用地膜（吨包）
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 3, 1, 'PRC-CB-001', '上料混配', '0', '吹膜车间', '吹膜一线', 10, 0.5, 0.2, '0', 3, '吹膜一线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=3 AND step_seq=10 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 3, 5, 'PRC-CB-005', '吹膜收卷', '0', '吹膜车间', '吹膜一线', 20, 1.2, 0.4, '1', 3, '吹膜一线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=3 AND step_seq=20 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 3, 6, 'PRC-CB-006', '过程检验', '2', '吹膜车间', '吹膜一线', 30, 0.5, 0.1, '0', NULL, NULL, '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=3 AND step_seq=30 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 3, 11, 'PRC-CB-011', '吨包灌装', '3', '包装车间', '自动包装线', 40, 0.4, 0.2, '0', 4, '自动包装线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=3 AND step_seq=40 AND del_flag='0');
INSERT INTO mms_route_process (route_id, process_id, process_code, process_name, process_type, workshop, line, step_seq, std_time, prep_time, is_key_process, resource_id, resource_name, del_flag, create_by, create_time)
SELECT 3, 9, 'PRC-CB-009', '码垛入库', '3', '包装车间', '自动包装线', 50, 0.3, 0.1, '0', 4, '自动包装线', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_route_process WHERE route_id=3 AND step_seq=50 AND del_flag='0');

-- ---------------------------------------------------------------
-- 7. BOM（生产管控-BOM管理，物料取自 WMS 物料主数据）
-- ---------------------------------------------------------------
INSERT INTO mms_bom (bom_id, bom_no, bom_name, product_id, product_code, product_name, bom_type, version, base_qty, base_unit, status, effective_date, remark, del_flag, create_by, create_time)
SELECT 1, 'BOM-CB-001', 'PE给水管 dn110 BOM', 9010, 'MAT0031', 'PE给水管 dn110', '0', '1.0', 1, '4', '1', '2026-12-01', '按 1 吨成品核算；PE100 管材级树脂', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom WHERE bom_no='BOM-CB-001' AND del_flag='0');
INSERT INTO mms_bom (bom_id, bom_no, bom_name, product_id, product_code, product_name, bom_type, version, base_qty, base_unit, status, effective_date, remark, del_flag, create_by, create_time)
SELECT 2, 'BOM-CB-002', 'PPR冷热水管 dn25 BOM', 9011, 'MAT0032', 'PPR冷热水管 dn25', '0', '1.0', 1, '4', '1', '2026-12-01', '按 1 吨成品核算；PP-R 管材级粒料（沿用物料主数据 PP树脂）', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom WHERE bom_no='BOM-CB-002' AND del_flag='0');
INSERT INTO mms_bom (bom_id, bom_no, bom_name, product_id, product_code, product_name, bom_type, version, base_qty, base_unit, status, effective_date, remark, del_flag, create_by, create_time)
SELECT 3, 'BOM-CB-003', '农用地膜（吨包）BOM', 9013, 'MAT0034', '农用地膜（吨包）', '0', '1.0', 1, '4', '1', '2026-12-01', '按 1 吨成品核算；吨包袋由包装车间按需领用', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom WHERE bom_no='BOM-CB-003' AND del_flag='0');

INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 1, 10, 9002, 'MAT0023', 'PE树脂（粒料）', '管材级 PE100', '4', 0.985, 1.5, '1', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=1 AND material_code='MAT0023' AND del_flag='0');
INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 1, 20, 9014, 'MAT0035', '塑料破碎回料（副产物）', '回收级', '4', 0.015, 0, '0', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=1 AND material_code='MAT0035' AND del_flag='0');
INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 1, 30, 9006, 'MAT0027', '编织袋', '25kg 白色加印', '11', 40, 0, '0', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=1 AND material_code='MAT0027' AND del_flag='0');
INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 1, 40, 9007, 'MAT0028', 'PE内膜袋', '工业级 25kg', '11', 40, 0, '0', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=1 AND material_code='MAT0028' AND del_flag='0');
INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 1, 50, 9009, 'MAT0030', '合格证标签', '中博塑料 品质合格', '25', 40, 0, '0', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=1 AND material_code='MAT0030' AND del_flag='0');

INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 2, 10, 9001, 'MAT0022', 'PP树脂（粒料）', '管材级 PP-R（沿用主数据规格）', '4', 0.985, 1.5, '1', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=2 AND material_code='MAT0022' AND del_flag='0');
INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 2, 20, 9006, 'MAT0027', '编织袋', '25kg 白色加印', '11', 40, 0, '0', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=2 AND material_code='MAT0027' AND del_flag='0');
INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 2, 30, 9007, 'MAT0028', 'PE内膜袋', '工业级 25kg', '11', 40, 0, '0', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=2 AND material_code='MAT0028' AND del_flag='0');
INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 2, 40, 9009, 'MAT0030', '合格证标签', '中博塑料 品质合格', '25', 40, 0, '0', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=2 AND material_code='MAT0030' AND del_flag='0');

INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 3, 10, 9002, 'MAT0023', 'PE树脂（粒料）', '地膜级 PE（沿用主数据）', '4', 0.96, 3, '1', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=3 AND material_code='MAT0023' AND del_flag='0');
INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 3, 20, 9014, 'MAT0035', '塑料破碎回料（副产物）', '回收级', '4', 0.04, 0, '0', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=3 AND material_code='MAT0035' AND del_flag='0');
INSERT INTO mms_bom_detail (bom_id, seq, material_id, material_code, material_name, spec_model, unit, usage_qty, loss_rate, is_key_material, supply_type, del_flag, create_by, create_time)
SELECT 3, 30, 9009, 'MAT0030', '合格证标签', '中博塑料 品质合格', '25', 1, 0, '0', '1', '0', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM mms_bom_detail WHERE bom_id=3 AND material_code='MAT0030' AND del_flag='0');

-- ---------------------------------------------------------------
-- 8. 称重工位（生产执行-称重打标设备，绑定产线资源）
-- ---------------------------------------------------------------
UPDATE mms_device SET device_name='中博一号称重工位', resource_id=1, label_template_id=1, online_status='1', dept_id=200, remark='挤出一号线称重工位（电子秤 COM3 SICS）', update_by='admin', update_time=NOW() WHERE id=1 AND device_code='CB-CW-01';

INSERT INTO mms_device (id, device_code, device_name, dept_id, scale_port, scale_baud, scale_protocol, printer_ip, printer_port, printer_lang, resource_id, label_template_id, online_status, create_by, create_time, remark, del_flag)
SELECT 2, 'CB-CW-02', '中博二号称重工位', 200, 'COM4', 9600, 'SICS', '127.0.0.1', 9100, 'ZPL2', 2, 1, '0', 'admin', NOW(), '挤出二号线称重工位（电子秤 COM4 SICS）', '0'
WHERE NOT EXISTS (SELECT 1 FROM mms_device WHERE device_code='CB-CW-02' AND del_flag='0');

-- ---------------------------------------------------------------
-- 9. 计量器具（清理「测试数据」遗留，按塑料行业检验需求初始化）
-- ---------------------------------------------------------------
UPDATE qms_gauge SET del_flag='1', update_by='admin', update_time=NOW() WHERE gauge_no IN ('TEST-GG-001','TEST-GG-002','TEST-GG-003','TEST-GG-004','TEST-GG-005','Gauge001') AND del_flag='0';

INSERT INTO qms_gauge (gauge_no, gauge_name, gauge_type, precision_val, measure_range, calib_cycle, last_calib_date, next_calib_date, gauge_status, status, del_flag, create_by, create_time, remark)
SELECT 'CB-CW-01-SCALE', '中博一号称重工位-电子秤', '称量类', '≤50g', '0-300kg', 12, '2026-06-10', '2027-06-10', '0', '0', '0', 'admin', NOW(), '称重打标联调用秤（国标感量要求：分度值≤50g）'
WHERE NOT EXISTS (SELECT 1 FROM qms_gauge WHERE gauge_no='CB-CW-01-SCALE' AND del_flag='0');
INSERT INTO qms_gauge (gauge_no, gauge_name, gauge_type, precision_val, measure_range, calib_cycle, last_calib_date, next_calib_date, gauge_status, status, del_flag, create_by, create_time, remark)
SELECT 'CB-CW-02-SCALE', '中博二号称重工位-电子秤', '称量类', '≤50g', '0-300kg', 12, '2026-06-10', '2027-06-10', '0', '0', '0', 'admin', NOW(), '挤出二号线称重打标用秤'
WHERE NOT EXISTS (SELECT 1 FROM qms_gauge WHERE gauge_no='CB-CW-02-SCALE' AND del_flag='0');
INSERT INTO qms_gauge (gauge_no, gauge_name, gauge_type, precision_val, measure_range, calib_cycle, last_calib_date, next_calib_date, gauge_status, status, del_flag, create_by, create_time, remark)
SELECT 'ZB-GG-001', '电子天平', '称量类', '0.1g', '0-3kg', 12, '2026-07-01', '2027-07-01', '0', '0', '0', 'admin', NOW(), '配料称量、助剂小料称重'
WHERE NOT EXISTS (SELECT 1 FROM qms_gauge WHERE gauge_no='ZB-GG-001' AND del_flag='0');
INSERT INTO qms_gauge (gauge_no, gauge_name, gauge_type, precision_val, measure_range, calib_cycle, last_calib_date, next_calib_date, gauge_status, status, del_flag, create_by, create_time, remark)
SELECT 'ZB-GG-002', '数显游标卡尺', '量具类', '0.01mm', '0-150mm', 6, '2026-09-15', '2027-03-15', '0', '0', '0', 'admin', NOW(), '管材外径/不圆度测量'
WHERE NOT EXISTS (SELECT 1 FROM qms_gauge WHERE gauge_no='ZB-GG-002' AND del_flag='0');
INSERT INTO qms_gauge (gauge_no, gauge_name, gauge_type, precision_val, measure_range, calib_cycle, last_calib_date, next_calib_date, gauge_status, status, del_flag, create_by, create_time, remark)
SELECT 'ZB-GG-003', '壁厚千分尺', '量具类', '0.001mm', '0-25mm', 6, '2026-09-15', '2027-03-15', '0', '0', '0', 'admin', NOW(), '管材壁厚测量（GB/T 8806）'
WHERE NOT EXISTS (SELECT 1 FROM qms_gauge WHERE gauge_no='ZB-GG-003' AND del_flag='0');
INSERT INTO qms_gauge (gauge_no, gauge_name, gauge_type, precision_val, measure_range, calib_cycle, last_calib_date, next_calib_date, gauge_status, status, del_flag, create_by, create_time, remark)
SELECT 'ZB-GG-004', '静液压试验机', '其他', '0.1MPa', '0-10MPa', 12, '2026-06-20', '2027-06-20', '0', '0', '0', 'admin', NOW(), '管材静液压试验（GB/T 6111）'
WHERE NOT EXISTS (SELECT 1 FROM qms_gauge WHERE gauge_no='ZB-GG-004' AND del_flag='0');
INSERT INTO qms_gauge (gauge_no, gauge_name, gauge_type, precision_val, measure_range, calib_cycle, last_calib_date, next_calib_date, gauge_status, status, del_flag, create_by, create_time, remark)
SELECT 'ZB-GG-005', '熔体流动速率仪', '分析类', '0.01g/10min', '0.1-50g/10min', 12, '2026-08-01', '2027-08-01', '0', '0', '0', 'admin', NOW(), '原料/成品熔指检测'
WHERE NOT EXISTS (SELECT 1 FROM qms_gauge WHERE gauge_no='ZB-GG-005' AND del_flag='0');
INSERT INTO qms_gauge (gauge_no, gauge_name, gauge_type, precision_val, measure_range, calib_cycle, last_calib_date, next_calib_date, gauge_status, status, del_flag, create_by, create_time, remark)
SELECT 'ZB-GG-006', '恒温水浴箱', '监测类', '0.1℃', '5-100℃', 12, '2026-08-01', '2027-08-01', '0', '0', '0', 'admin', NOW(), '静液压试验恒温、尺寸稳定性'
WHERE NOT EXISTS (SELECT 1 FROM qms_gauge WHERE gauge_no='ZB-GG-006' AND del_flag='0');

-- ---------------------------------------------------------------
-- 10. 生产执行：异常记录清理与行业化重置
-- ---------------------------------------------------------------
UPDATE mms_abnormal SET del_flag='1', update_by='admin', update_time=NOW() WHERE abnormal_no IN ('YC202611190001','YC202611240001') AND del_flag='0';

INSERT INTO mms_abnormal (abnormal_id, abnormal_no, work_order_no, resource_id, resource_name, product_code, product_name, abnormal_type, severity, description, report_by, report_time, response_by, response_time, response_measure, impact_scope, handle_by, handle_time, close_time, handle_result, handle_method, root_cause, preventive_measure, downtime_hours, need_pursuit, status, remark, del_flag, create_by, create_time, dept_id)
SELECT 3, 'YC202612080001', 'WO202611200002', 1, '挤出一号线', 'MAT0031', 'PE给水管 dn110', '0', '1', '真空定径槽水温偏高，管材椭圆度接近上限，需降速运行并加密抽检', 'sunpeng', '2026-12-08 09:20:00', 'zhouyan', '2026-12-08 09:40:00', '降低牵引速度，补充冷却水并清理定径套水路', '挤出一号线产能下降约15%，持续2.5小时', 'xuzhi', '2026-12-08 11:30:00', '2026-12-08 12:10:00', '定径套水路疏通完成，水温恢复正常', '1', '定径槽冷却水路结垢导致换热效率下降', '纳入每周水路点检，定期除垢', 2.5, 0, '2', '闭坑记录：冷却水温监控预警值由28℃收紧至26℃', '0', 'sunpeng', '2026-12-08 09:25:00', 200
WHERE NOT EXISTS (SELECT 1 FROM mms_abnormal WHERE abnormal_no='YC202612080001' AND del_flag='0');
INSERT INTO mms_abnormal (abnormal_id, abnormal_no, work_order_no, resource_id, resource_name, product_code, product_name, abnormal_type, severity, description, report_by, report_time, impact_scope, need_pursuit, status, remark, del_flag, create_by, create_time, dept_id)
SELECT 4, 'YC202612100001', 'WO202611250003', 3, '吹膜一线', 'MAT0034', '农用地膜（吨包）', '0', '1', '地膜收卷张力波动，膜面出现轻微褶皱，影响外观质量', 'sunpeng', '2026-12-10 08:40:00', '吹膜一线降速运行，褶皱卷隔离待检', 0, '0', '待机修班检查收卷张力控制系统', '0', 'sunpeng', '2026-12-10 08:45:00', 200
WHERE NOT EXISTS (SELECT 1 FROM mms_abnormal WHERE abnormal_no='YC202612100001' AND del_flag='0');

-- ---------------------------------------------------------------
-- 11. 生产执行：派工单/工单/卷明细行业口径对齐
-- ---------------------------------------------------------------
UPDATE mms_dispatch SET product_code='MAT0034', product_name='农用地膜（吨包）', process_name='吨包灌装', resource_id=3, resource_name='吹膜一线', update_by='admin', update_time=NOW() WHERE dispatch_id=1 AND dispatch_no='DD-LIANTIAO-01' AND del_flag='0';

UPDATE mms_work_order SET resource_id=1 WHERE work_order_id=1 AND resource_name='挤出一号线' AND del_flag='0';
UPDATE mms_work_order SET resource_id=2 WHERE work_order_id=2 AND resource_name='挤出二号线' AND del_flag='0';
UPDATE mms_work_order SET product_code='MAT0034', product_name='农用地膜（吨包）', update_by='admin', update_time=NOW() WHERE work_order_id=3 AND work_order_no='WO202611250003' AND del_flag='0';

-- 卷明细机台与吨包口径对齐（原联调数据挂在挤出一号线名下）
UPDATE mms_roll SET machine_no='吹膜一线' WHERE work_order_id=3 AND del_flag='0' AND machine_no='挤出一号线';

-- 新增一张待审核工单：PVC-U排水管（生产执行示例数据）
INSERT INTO mms_work_order (work_order_id, work_order_no, order_type, source_type, product_id, product_code, product_name, spec_model, unit, plan_qty, resource_id, resource_name, plan_start, plan_finish, priority, status, remark, del_flag, create_by, create_time, dept_id)
SELECT 6, 'WO202612100001', '0', '3', 9012, 'MAT0033', 'PVC-U排水管 dn110', '国标 4m/根', '4', 60.000, 2, '挤出二号线', '2026-12-11 08:00:00', '2026-12-13 20:00:00', 1, '0', '曲靖市政排水管网订单（GB/T 5836）', '0', 'admin', NOW(), 200
WHERE NOT EXISTS (SELECT 1 FROM mms_work_order WHERE work_order_no='WO202612100001' AND del_flag='0');

-- ---------------------------------------------------------------
-- 12. 验证查询（执行后人工核对）
-- ---------------------------------------------------------------
SELECT '=== 车间产线(QMS) ===' AS info;
SELECT workshop_id, parent_id, workshop_code, workshop_name, node_type FROM qms_workshop WHERE del_flag='0' ORDER BY workshop_id;
SELECT '=== 车间/产线/工位(MMS) ===' AS info;
SELECT workshop_id, workshop_code, workshop_name FROM mms_workshop WHERE del_flag='0' ORDER BY workshop_id;
SELECT line_id, line_code, line_name, workshop_id FROM mms_line WHERE del_flag='0' ORDER BY line_id;
SELECT station_id, station_code, station_name, line_id, station_type FROM mms_station WHERE del_flag='0' ORDER BY station_id;
SELECT '=== 工序 ===' AS info;
SELECT process_id, process_code, process_name, process_type, is_key_process FROM mms_process WHERE del_flag='0' ORDER BY process_id;
SELECT '=== 资源 ===' AS info;
SELECT resource_id, resource_code, resource_name, rate, rate_unit, workshop_name, line_name FROM mms_resource WHERE del_flag='0' ORDER BY resource_id;
SELECT '=== 班组 ===' AS info;
SELECT team_id, team_code, team_name, leader, remark FROM mms_team WHERE del_flag='0' ORDER BY team_id;
SELECT '=== 工艺路线 ===' AS info;
SELECT route_id, route_no, route_name, product_code, status, process_count, total_std_time FROM mms_route WHERE del_flag='0' ORDER BY route_id;
SELECT route_id, step_seq, process_code, process_name FROM mms_route_process WHERE del_flag='0' ORDER BY route_id, step_seq;
SELECT '=== BOM ===' AS info;
SELECT bom_id, bom_no, bom_name, product_code, base_qty, base_unit, status FROM mms_bom WHERE del_flag='0' ORDER BY bom_id;
SELECT bom_id, seq, material_code, material_name, usage_qty, unit, loss_rate FROM mms_bom_detail WHERE del_flag='0' ORDER BY bom_id, seq;
SELECT '=== 称重工位/计量器具 ===' AS info;
SELECT id, device_code, device_name, resource_id, online_status FROM mms_device WHERE del_flag='0' ORDER BY id;
SELECT gauge_no, gauge_name, gauge_type, precision_val, next_calib_date FROM qms_gauge WHERE del_flag='0' ORDER BY gauge_id;
SELECT '=== 异常/派工/工单 ===' AS info;
SELECT abnormal_no, resource_name, product_name, status, del_flag FROM mms_abnormal ORDER BY abnormal_id;
SELECT dispatch_no, product_code, product_name, process_name, resource_name FROM mms_dispatch WHERE del_flag='0';
SELECT work_order_id, work_order_no, product_code, product_name, plan_qty, resource_name, status FROM mms_work_order WHERE del_flag='0' ORDER BY work_order_id;
