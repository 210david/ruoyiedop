-- ============================================================================
-- 云南云淀淀粉有限公司 示例业务数据初始化（2026-11-25）
-- 顺序：组织架构 → 用户角色 → 仓库 → 物料 → 客户/供应商 → 采购 → 入库/库存 → 销售/发货 → 出库
-- 约束：编码符合 mk_number_rule 格式；金额=数量×单价；批次/效期自洽；不新增表与字段
-- 执行前确认：业务数据与主数据已清零
-- ============================================================================
USE `RUOYI_YDDF`;

-- ---------------------------------------------------------------- 1. 组织架构
UPDATE sys_dept SET dept_name='云南云淀淀粉有限公司', leader='杨志强', leader_id=0, charge_leader_id=0, staff_count=86, order_num=0 WHERE dept_id=100;
UPDATE sys_dept SET dept_name='总经办',       order_num=1, staff_count=6  WHERE dept_id=105;
UPDATE sys_dept SET dept_name='采购部',       order_num=2, staff_count=5  WHERE dept_id=107;
UPDATE sys_dept SET dept_name='销售部',       order_num=3, staff_count=10 WHERE dept_id=104;
UPDATE sys_dept SET dept_name='生产部',       order_num=4, staff_count=38 WHERE dept_id=200;
UPDATE sys_dept SET dept_name='质检部',       order_num=5, staff_count=7  WHERE dept_id=101;
UPDATE sys_dept SET dept_name='财务部',       order_num=6, staff_count=6  WHERE dept_id=106;
UPDATE sys_dept SET dept_name='研发技术部',   order_num=7, staff_count=8  WHERE dept_id=103;
UPDATE sys_dept SET dept_name='仓储物流部', parent_id=100, ancestors='0,100', order_num=8, staff_count=6, status='0', del_flag='0' WHERE dept_id=108;

-- ---------------------------------------------------------------- 2. 用户（软删旧用户，新增示例用户，密码统一 admin123）
UPDATE sys_user SET del_flag='2' WHERE user_id <> 1;
INSERT INTO sys_user (user_id, dept_id, user_name, nick_name, user_type, email, phonenumber, sex, password, status, del_flag, create_by, create_time, remark)
VALUES
 (200, 100, 'yangzhiqiang', '杨志强', '00', 'yzq@yddf.com',  '13800000001', '0', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', 'admin', NOW(), '总经理'),
 (201, 104, 'wangli',       '王丽',   '00', 'wl@yddf.com',   '13800000002', '1', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', 'admin', NOW(), '销售经理'),
 (202, 104, 'zhaoming',     '赵明',   '00', 'zm@yddf.com',   '13800000003', '0', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', 'admin', NOW(), '销售代表'),
 (203, 107, 'liuqiang',     '刘强',   '00', 'lq@yddf.com',   '13800000004', '0', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', 'admin', NOW(), '采购经理'),
 (204, 107, 'chenjun',      '陈军',   '00', 'cj@yddf.com',   '13800000005', '0', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', 'admin', NOW(), '采购员'),
 (205, 108, 'zhouyan',      '周燕',   '00', 'zy@yddf.com',   '13800000006', '1', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', 'admin', NOW(), '仓库主管'),
 (206, 108, 'sunpeng',      '孙鹏',   '00', 'sp@yddf.com',   '13800000007', '0', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', 'admin', NOW(), '仓管员'),
 (207, 101, 'wumei',        '吴梅',   '00', 'wm@yddf.com',   '13800000008', '1', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', 'admin', NOW(), '质检员'),
 (208, 106, 'tangjie',      '唐洁',   '00', 'tj@yddf.com',   '13800000009', '1', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', 'admin', NOW(), '财务会计');

INSERT INTO sys_user_role (user_id, role_id) VALUES
 (200,104),(200,102),(201,301),(202,302),(203,501),(204,502),
 (205,400),(206,401),(206,402),(207,120),(208,611);

-- 部门负责人回填
UPDATE sys_dept SET leader='杨志强', leader_id=200 WHERE dept_id=100;
UPDATE sys_dept SET leader='刘强',   leader_id=203 WHERE dept_id=107;
UPDATE sys_dept SET leader='王丽',   leader_id=201 WHERE dept_id=104;
UPDATE sys_dept SET leader='周燕',   leader_id=205 WHERE dept_id=108;
UPDATE sys_dept SET leader='吴梅',   leader_id=207 WHERE dept_id=101;

-- ---------------------------------------------------------------- 3. 仓库（编码规则 WH##，current_seq 4→10）
INSERT INTO wms_warehouse (warehouse_id, parent_id, ancestors, node_type, warehouse_code, warehouse_name, dept_id, manager_id, status, del_flag, create_by, create_time) VALUES
 (9001, 0, '0',     '1', 'WH05', '原料库',           108, 205, '0', '0', 'admin', NOW()),
 (9002, 0, '0',     '1', 'WH06', '辅料库',           108, 205, '0', '0', 'admin', NOW()),
 (9003, 0, '0',     '1', 'WH07', '包装材料库',       108, 205, '0', '0', 'admin', NOW()),
 (9004, 0, '0',     '1', 'WH08', '成品库',           108, 205, '0', '0', 'admin', NOW()),
 (9005, 0, '0',     '1', 'WH09', '半成品周转库',     108, 205, '0', '0', 'admin', NOW()),
 (9006, 0, '0',     '1', 'WH10', '待检/不合格品库',  108, 205, '0', '0', 'admin', NOW());
UPDATE mk_number_rule SET current_seq=10 WHERE rule_code='wms_warehouse';
-- 各仓库默认仓位（node_type 3=仓位）
INSERT INTO wms_warehouse (warehouse_id, parent_id, ancestors, node_type, warehouse_code, warehouse_name, dept_id, manager_id, status, del_flag, create_by, create_time) VALUES
 (9101, 9001, '0,9001', '3', 'WH05-01', '原料库-01库位', 108, 205, '0', '0', 'admin', NOW()),
 (9102, 9002, '0,9002', '3', 'WH06-01', '辅料库-01库位', 108, 205, '0', '0', 'admin', NOW()),
 (9103, 9003, '0,9003', '3', 'WH07-01', '包装材料库-01库位', 108, 205, '0', '0', 'admin', NOW()),
 (9104, 9004, '0,9004', '3', 'WH08-01', '成品库-01库位', 108, 205, '0', '0', 'admin', NOW()),
 (9105, 9004, '0,9004', '3', 'WH08-02', '成品库-02库位', 108, 205, '0', '0', 'admin', NOW()),
 (9106, 9006, '0,9006', '3', 'WH10-01', '待检库-01库位', 108, 205, '0', '0', 'admin', NOW());

-- ---------------------------------------------------------------- 4. 物料（编码规则 MAT####，current_seq 21→35）
INSERT INTO wms_material (material_id, material_code, material_name, material_type, spec_model, unit, is_batch_manage, is_expiry_manage, shelf_life_days, expiry_alert_days, safety_stock_min, safety_stock_max, cost_price, status, del_flag, create_by, create_time) VALUES
 (9001, 'MAT0022', '玉米（干籽粒）',        '0', '国标二等 水分≤14%', '4', '1', '1', 180, 30, 200, 1000, 2850, '0', '0', 'admin', NOW()),
 (9002, 'MAT0023', '马铃薯（鲜薯）',        '0', '加工型 淀粉含量≥15%', '4', '1', '1', 30, 7, 100, 600, 1250, '0', '0', 'admin', NOW()),
 (9003, 'MAT0024', '木薯淀粉（外购）',      '0', '食品级 25kg/袋',      '17', '1', '1', 730, 60, 5, 50, 5300, '0', '0', 'admin', NOW()),
 (9004, 'MAT0025', '食品级磷酸盐',          '3', '三聚磷酸钠 25kg/袋',  '17', '1', '1', 1095, 90, 10, 50, 98, '0', '0', 'admin', NOW()),
 (9005, 'MAT0026', '白砂糖',                '3', '一级 50kg/袋',        '17', '1', '1', 1095, 90, 20, 100, 62, '0', '0', 'admin', NOW()),
 (9006, 'MAT0027', '编织袋',                '3', '25kg 白色加印',       '11', '0', '0', NULL, NULL, 5000, 50000, 1.85, '0', '0', 'admin', NOW()),
 (9007, 'MAT0028', 'PE内膜袋',              '3', '食品级 25kg',         '11', '0', '0', NULL, NULL, 5000, 50000, 0.65, '0', '0', 'admin', NOW()),
 (9008, 'MAT0029', '纸箱',                  '3', '五层瓦楞 570×370×250','0',  '0', '0', NULL, NULL, 1000, 10000, 4.2, '0', '0', 'admin', NOW()),
 (9009, 'MAT0030', '合格证标签',            '3', '云淀淀粉 品质合格',   '25', '0', '0', NULL, NULL, 5000, 50000, 0.12, '0', '0', 'admin', NOW()),
 (9010, 'MAT0031', '玉米淀粉',              '2', '食用一级 25kg/袋',    '17', '1', '1', 730, 90, 3000, 30000, 3420, '0', '0', 'admin', NOW()),
 (9011, 'MAT0032', '马铃薯淀粉',            '2', '食用优级 25kg/袋',    '17', '1', '1', 730, 90, 2000, 20000, 4380, '0', '0', 'admin', NOW()),
 (9012, 'MAT0033', '变性淀粉 YDS-01',       '2', '乙酰化双淀粉 25kg/袋','17', '1', '1', 730, 90, 1000, 10000, 4950, '0', '0', 'admin', NOW()),
 (9013, 'MAT0034', '玉米淀粉（吨袋）',      '2', '食用一级 1000kg/吨袋','4',  '1', '1', 730, 90, 20, 300, 3450, '0', '0', 'admin', NOW()),
 (9014, 'MAT0035', '玉米浆（半成品）',      '1', '浓缩液 固形物≥45%',   '17', '1', '1', 3, 1, NULL, NULL, 850, '0', '0', 'admin', NOW());
UPDATE mk_number_rule SET current_seq=35 WHERE rule_code='wms_material';

-- ---------------------------------------------------------------- 5. 客户（KH+yyyyMMdd+4位）
INSERT INTO mk_customer (customer_id, customer_no, customer_name, credit_code, customer_level, customer_source, industry, company_size, province, city, district, address, customer_status, first_contact_date, cooperation_date, total_amount, user_id, dept_id, del_flag, create_by, create_time, remark) VALUES
 (9001, 'KH202611250001', '昆明云味食品有限公司',       '91530100MA6YDDF01A', '1', '2', '食品制造', '2', '云南省', '昆明市', '官渡区', '昆明市官渡区食品工业园云淀路18号',    '0', '2026-10-20', '2026-11-05', 136000, 201, 104, '0', 'admin', NOW(), 'KA客户 月结30天'),
 (9002, 'KH202611250002', '曲靖绿源饲料有限公司',       '91530300MA6YDDF02B', '2', '2', '饲料加工', '2', '云南省', '曲靖市', '麒麟区', '曲靖市麒麟区珠街工业园区8号',         '0', '2026-10-28', '2026-11-10', 0,      202, 104, '0', 'admin', NOW(), '采购玉米蛋白粉意向'),
 (9003, 'KH202611250003', '贵州山泉纸业有限责任公司',   '91520200MA6YDDF03C', '2', '1', '造纸',     '3', '贵州省', '贵阳市', '白云区', '贵阳市白云区铝工业加工园12号',        '0', '2026-11-02', '2026-11-15', 0,      202, 104, '0', 'admin', NOW(), '造纸级玉米淀粉'),
 (9004, 'KH202611250004', '昆明品汇商贸有限公司',       '91530112MA6YDDF04D', '3', '3', '商贸流通', '1', '云南省', '昆明市', '五华区', '昆明市五华区学府路118号',             '0', '2026-11-08', '2026-11-18', 0,      201, 104, '0', 'admin', NOW(), '区域经销商'),
 (9005, 'KH202611250005', '昭通薯都食品加工厂',         '91530600MA6YDDF05E', '3', '1', '食品制造', '1', '云南省', '昭通市', '昭阳区', '昭通市昭阳区工业园区永丰路5号',       '0', '2026-11-12', '2026-11-20', 0,      202, 104, '0', 'admin', NOW(), '马铃薯淀粉需求'),
 (9006, 'KH202611250006', '大理苍源生物科技有限公司',   '91532900MA6YDDF06F', '4', '5', '生物科技', '2', '云南省', '大理州', '大理市', '大理市经济技术开发区创新路2号',       '0', '2026-11-22', NULL,        0,      201, 104, '0', 'admin', NOW(), '变性淀粉样品测试中');
UPDATE mk_number_rule SET current_seq=6, current_date_str='20261125' WHERE rule_code='customer';

-- ---------------------------------------------------------------- 6. 供应商（SUP####，current_seq 10→16）
INSERT INTO wms_supplier (supplier_id, supplier_code, supplier_name, supplier_short_name, supplier_type, supplier_level, unified_credit_code, contact_person, contact_phone, address, bank_name, bank_account, tax_number, status, del_flag, create_by, create_time, remark) VALUES
 (9001, 'SUP0011', '曲靖汇丰玉米收储有限公司',   '曲靖汇丰',   '0', '0', '91530300MA6YDDG01A', '马建国', '13987654001', '曲靖市沾益区龙华街道粮库路1号',   '中国农业银行曲靖沾益支行', '24105601040012345', '91530300MA6YDDG01A', '0', '0', 'admin', NOW(), '玉米主供商 年供5万吨'),
 (9002, 'SUP0012', '昭通天驰马铃薯种植合作社',   '昭通天驰',   '0', '1', '91530600MA6YDDG02B', '普天贵', '13987654002', '昭通市昭阳区永丰镇簸箕村',         '中国邮政储蓄银行昭阳区支行', '936011010029876543', '91530600MA6YDDG02B', '0', '0', 'admin', NOW(), '鲜薯季节性供应'),
 (9003, 'SUP0013', '南宁泰源木薯淀粉有限公司',   '南宁泰源',   '0', '2', '91450100MA6YDDG03C', '黄志远', '13987654003', '南宁市江南区吴圩镇明阳工业区',     '中国工商银行南宁江南支行', '21021100092345678', '91450100MA6YDDG03C', '0', '0', 'admin', NOW(), '木薯淀粉外购'),
 (9004, 'SUP0014', '昆明鑫达包装制品有限公司',   '昆明鑫达',   '3', '1', '91530100MA6YDDG04D', '李红梅', '13987654004', '昆明市呈贡区斗南工业园区26号',     '中国建设银行昆明呈贡支行', '53001980036012345', '91530100MA6YDDG04D', '0', '0', 'admin', NOW(), '编织袋/内膜袋'),
 (9005, 'SUP0015', '云南联创食品添加剂有限公司', '云南联创',   '0', '2', '91530100MA6YDDG05E', '张伟东', '13987654005', '昆明市西山区海口工业园12号',       '中国银行昆明西山支行',     '45635100018876543', '91530100MA6YDDG05E', '0', '0', 'admin', NOW(), '添加剂/白砂糖'),
 (9006, 'SUP0016', '昆明汇祥印务有限公司',       '昆明汇祥',   '3', '2', '91530100MA6YDDG06F', '徐汇',   '13987654006', '昆明市官渡区矣六街道广福路',       '中国农业银行昆明官渡支行', '24108901040098765', '91530100MA6YDDG06F', '0', '0', 'admin', NOW(), '纸箱/标签印刷');
UPDATE mk_number_rule SET current_seq=16 WHERE rule_code='wms_supplier';

-- ---------------------------------------------------------------- 7. 采购订单（CG+yyyyMMdd+4位）
INSERT INTO pms_purchase_order (order_id, order_no, supplier_id, supplier_name, warehouse_id, status, order_date, expect_delivery_date, actual_delivery_date, total_qty, total_amount, received_amount, buyer_id, buyer_name, dept_id, dept_name, payment_method, payment_days, del_flag, create_by, create_time, remark) VALUES
 (9001, 'CG202611250001', 9001, '曲靖汇丰玉米收储有限公司',   9001, '5', '2026-11-05', '2026-11-18', '2026-11-17', 300, 855000, 855000, 204, '陈军', 107, '采购部', '1', 30, '0', 'admin', '2026-11-05 09:30:00', '四季度玉米收储 已全部到货'),
 (9002, 'CG202611250002', 9004, '昆明鑫达包装制品有限公司',   9003, '5', '2026-11-10', '2026-11-22', '2026-11-21', 40000, 50000, 50000, 204, '陈军', 107, '采购部', '1', 30, '0', 'admin', '2026-11-10 14:00:00', '编织袋+内膜袋'),
 (9003, 'CG202611250003', 9003, '南宁泰源木薯淀粉有限公司',   9004, '4', '2026-11-18', '2026-11-30', NULL, 1600, 224000, 140000, 203, '刘强', 107, '采购部', '1', 45, '0', 'admin', '2026-11-18 10:20:00', '首批25吨已到，余15吨在途');
INSERT INTO pms_purchase_order_detail (detail_id, order_id, material_id, material_code, material_name, spec_model, unit, qty, unit_price, amount, received_qty, del_flag, create_by, create_time) VALUES
 (9001, 9001, 9001, 'MAT0022', '玉米（干籽粒）', '国标二等 水分≤14%', '4', 300, 2850, 855000, 300, '0', 'admin', NOW()),
 (9002, 9002, 9006, 'MAT0027', '编织袋', '25kg 白色加印', '11', 20000, 1.85, 37000, 20000, '0', 'admin', NOW()),
 (9003, 9002, 9007, 'MAT0028', 'PE内膜袋', '食品级 25kg', '11', 20000, 0.65, 13000, 20000, '0', 'admin', NOW()),
 (9004, 9003, 9003, 'MAT0024', '木薯淀粉（外购）', '食品级 25kg/袋', '17', 1600, 140, 224000, 1000, '0', 'admin', NOW());
UPDATE mk_number_rule SET current_seq=3, current_date_str='20261125' WHERE rule_code='pms_purchase';

-- ---------------------------------------------------------------- 8. 入库单 + 库存（RK+yyyyMMdd+4位）
INSERT INTO wms_inbound_order (order_id, order_no, order_type, supplier_id, warehouse_id, status, inbound_date, complete_date, total_qty, total_amount, del_flag, create_by, create_time, dept_id, remark) VALUES
 (9001, 'RK202611250001', '0', 9001, 9001, '3', '2026-11-17', '2026-11-17 16:30:00', 300, 855000, '0', 'admin', '2026-11-17 08:00:00', 108, '玉米收储入原料库'),
 (9002, 'RK202611250002', '0', 9004, 9003, '3', '2026-11-21', '2026-11-21 15:00:00', 40000, 50000, '0', 'admin', '2026-11-21 09:00:00', 108, '包装材料到货'),
 (9003, 'RK202611250003', '1', NULL,  9004, '3', '2026-11-20', '2026-11-20 17:00:00', 11000, 37800, '0', 'admin', '2026-11-20 08:30:00', 108, '生产完工入库：玉米淀粉+马铃薯淀粉'),
 (9004, 'RK202611250004', '0', 9003, 9004, '2', '2026-11-26', NULL, 625, 35000, '0', 'admin', '2026-11-25 11:00:00', 108, '木薯淀粉首批25吨 待上架');
INSERT INTO wms_inbound_order_detail (detail_id, order_id, material_id, plan_qty, received_qty, putaway_qty, batch_no, production_date, expiry_date, unit_price, del_flag, create_by, create_time, ext_batch_no) VALUES
 (9001, 9001, 9001, 300, 300, 300, 'YM20261115-01', '2026-11-15', '2027-05-14', 2850, '0', 'admin', NOW(), 'HFC2026-118'),
 (9002, 9002, 9006, 20000, 20000, 20000, NULL, NULL, NULL, 1.85, '0', 'admin', NOW(), 'XD-B20261118'),
 (9003, 9002, 9007, 20000, 20000, 20000, NULL, NULL, NULL, 0.65, '0', 'admin', NOW(), 'XD-N20261118'),
 (9004, 9003, 9010, 8000, 8000, 8000, 'CP20261120-01', '2026-11-20', '2028-11-19', 3420, '0', 'admin', NOW(), NULL),
 (9005, 9003, 9011, 3000, 3000, 3000, 'CP20261120-01', '2026-11-20', '2028-11-19', 4380, '0', 'admin', NOW(), NULL),
 (9006, 9004, 9003, 625, 625, 0, 'MY20261110-01', '2026-11-10', '2028-11-08', 56, '0', 'admin', NOW(), 'TY2026-B1108');
UPDATE mk_number_rule SET current_seq=4, current_date_str='20261125' WHERE rule_code='wms_inbound';

-- 库存（与已完成入库一致；玉米淀粉已扣销售出库 2000 袋 → 6000）
INSERT INTO wms_inventory (inventory_id, material_id, warehouse_id, location_id, batch_no, production_date, expiry_date, qty, lock_qty, version, del_flag, create_by, create_time, remark) VALUES
 (9001, 9001, 9001, 9101, 'YM20261115-01', '2026-11-15', '2027-05-14', 300, 0, 1, '0', 'admin', NOW(), '玉米 原料库'),
 (9002, 9006, 9003, 9103, NULL, NULL, NULL, 20000, 0, 1, '0', 'admin', NOW(), '编织袋 包装库'),
 (9003, 9007, 9003, 9103, NULL, NULL, NULL, 20000, 0, 1, '0', 'admin', NOW(), 'PE内膜袋 包装库'),
 (9004, 9010, 9004, 9104, 'CP20261120-01', '2026-11-20', '2028-11-19', 6000, 0, 2, '0', 'admin', NOW(), '玉米淀粉 已扣销售出库2000'),
 (9005, 9011, 9004, 9105, 'CP20261120-01', '2026-11-20', '2028-11-19', 3000, 0, 1, '0', 'admin', NOW(), '马铃薯淀粉 成品库');

-- ---------------------------------------------------------------- 9. 销售订单（SO+yyyyMMdd+4位）
INSERT INTO mk_order (order_id, order_no, customer_id, order_amount, shipped_qty, order_status, logistics_company, tracking_no, deliver_time, audit_by, audit_time, audit_opinion, user_id, dept_id, del_flag, create_by, create_time, remark) VALUES
 (9001, 'SO202611250001', 9001, 136000, 2000, '1', '云南顺捷物流有限公司', 'SJ2026112512', '2026-11-24 14:00:00', '王丽', '2026-11-23 10:00:00', '同意', 202, 104, '0', 'zhaoming', '2026-11-22 15:20:00', 'KA客户首单'),
 (9002, 'SO202611250002', 9003, 418000, 0, '0', NULL, NULL, NULL, NULL, NULL, NULL, 202, 104, '0', 'zhaoming', '2026-11-25 09:10:00', '造纸级淀粉大宗单 待审批');
INSERT INTO mk_order_item (item_id, order_id, line_no, material_id, material_code, product_name, product_spec, unit, quantity, shipped_qty, unit_price, subtotal, create_time, remark) VALUES
 (9001, 9001, 1, 9010, 'MAT0031', '玉米淀粉', '食用一级 25kg/袋', '17', 2000, 2000, 68, 136000, NOW(), '批次CP20261120-01'),
 (9002, 9002, 1, 9010, 'MAT0031', '玉米淀粉', '食用一级 25kg/袋', '17', 5000, 0, 66, 330000, NOW(), '造纸级'),
 (9003, 9002, 2, 9012, 'MAT0033', '变性淀粉 YDS-01', '乙酰化双淀粉 25kg/袋', '17', 1000, 0, 88, 88000, NOW(), NULL);
UPDATE mk_number_rule SET current_seq=2, current_date_str='20261125' WHERE rule_code='order';

-- 发货单（SH+yyyyMMdd+4位，关联出库单）
INSERT INTO mk_shipment (shipment_id, shipment_no, order_id, order_no, customer_id, customer_name, warehouse_id, warehouse_name, status, shipment_date, logistics_company, tracking_no, deliver_time, outbound_order_id, total_qty, total_amount, receiver_name, receiver_phone, receiver_address, shipper_id, shipper_name, del_flag, create_by, create_time) VALUES
 (9001, 'SH202611250001', 9001, 'SO202611250001', 9001, '昆明云味食品有限公司', 9004, '成品库', '3', '2026-11-24', '云南顺捷物流有限公司', 'SJ2026112512', '2026-11-24 14:00:00', 9001, 2000, 136000, '李云味', '15987650001', '昆明市官渡区食品工业园云淀路18号', 206, '孙鹏', '0', 'admin', NOW());
INSERT INTO mk_shipment_detail (detail_id, shipment_id, order_item_id, product_name, product_spec, material_id, material_code, material_name, spec_model, unit, order_qty, ship_qty, unit_price, amount, del_flag, create_by, create_time, batch_no) VALUES
 (9001, 9001, 9001, '玉米淀粉', '食用一级 25kg/袋', 9010, 'MAT0031', '玉米淀粉', '食用一级 25kg/袋', '17', 2000, 2000, 68, 136000, '0', 'admin', NOW(), 'CP20261120-01');
UPDATE mk_number_rule SET current_seq=1, current_date_str='20261125' WHERE rule_code='shipment';

-- 出库单（CK+yyyyMMdd+4位，销售出库已完成，扣减库存）
INSERT INTO wms_outbound_order (order_id, order_no, order_type, warehouse_id, status, outbound_date, complete_date, total_qty, del_flag, create_by, create_time, dept_id, remark) VALUES
 (9001, 'CK202611250001', '0', 9004, '3', '2026-11-24', '2026-11-24 13:30:00', 2000, '0', 'admin', '2026-11-24 08:00:00', 108, 'SO202611250001 销售出库');
INSERT INTO wms_outbound_order_detail (detail_id, order_id, material_id, batch_no, plan_qty, actual_qty, pick_qty, del_flag, create_by, create_time, fefo_batch_no) VALUES
 (9001, 9001, 9010, 'CP20261120-01', 2000, 2000, 2000, '0', 'admin', NOW(), 'CP20261120-01');
UPDATE mk_number_rule SET current_seq=1, current_date_str='20261125' WHERE rule_code='wms_outbound';
