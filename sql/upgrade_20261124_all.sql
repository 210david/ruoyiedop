-- ====================================================================
-- EDOP YHNY 生产升级脚本（2026-11-24 批次，唯一升级入口）
-- 目标库：edop_yhny（后端 84 / 前端 8084）
-- 前置：已应用 upgrade_20261119_all.sql（幂等，未应用过则先执行它）
-- 幂等：本脚本可重复执行，重复执行零副作用
--
-- 合并源文件（11-19 打包后全部增量）：
--   1) sql/upgrade_20261123_flow_data_leave_form.sql        补齐请假流程业务表
--   2) sql/oa_ledger.sql（11-23 终态版）                     综合办公全量安装
--   3) sql/upgrade_20261123_oa_driver_drop_driver_no.sql    司机台账去工号
--   4) sql/upgrade_20261123_oa_insurance_required_rules.sql 保单号放开必填
--   5) sql/upgrade_20261123_oa_insurance_drop_fields.sql    保险台账精简字段
--   6) sql/upgrade_20261123_oa_vehicle_owner_dept.sql       车辆所属部门ID
--   7) sql/upgrade_20261123_wms_material_cost_price.sql     物料成本价+库存金额权限
--   8) sql/upgrade_20261123_integration_binding_to_sysuser.sql 集成绑定改绑 sys_user
--   9) sql/ai_nav_intent.sql + sql/ai_nav_intent_core.sql   AI菜单直达（框架+116条意图）
--  10) sql/edop_connector_install.sql                       连接器全量幂等安装
--
-- 相对源脚本的合并修正：
--   A) 去掉全部 USE 硬编码，统一 DATABASE() 上下文执行；
--   B) 裸 ALTER（删列/加列）改为 information_schema 判断 + PREPARE 动态执行，
--      重复执行不报错；
--   C) OA 菜单重建段保留 sys_role_menu 中仍有效的授权（菜单ID固定不变），
--      仅清理指向已不存在菜单的孤儿授权；
--   D) 连接器 pjm:project:list 权限点的父菜单改为动态解析，无 pjm 模块的
--      环境（如本库）自动跳过，不再挂到不存在的 menu_id=906203 下；
--   E) ai_nav_intent_core 中 ai_9064621 意图在菜单创建后回填真实 menu_id。
-- ====================================================================

SET NAMES utf8mb4;

-- ============================================================
-- PART 1. 请假流程业务表 flow_data_leave_form
--   背景：11-18 流程表单同步时漏了请假的 CREATE TABLE，
--         flow_form.form_id=2(leave_form).table_name 指向不存在的表，
--         流程台账配置页选不到请假业务字段。
-- ============================================================
CREATE TABLE IF NOT EXISTS `flow_data_leave_form` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `title` varchar(200) DEFAULT NULL COMMENT '标题',
  `processNo` varchar(64) DEFAULT NULL COMMENT '流程编号',
  `urgency` varchar(20) DEFAULT NULL COMMENT '紧急程度',
  `signOpinion` varchar(4000) DEFAULT NULL COMMENT '签字意见',
  `printCount` int DEFAULT NULL COMMENT '打印次数',
  `procStatus` varchar(20) DEFAULT NULL COMMENT '流程状态',
  `sqr` varchar(1000) DEFAULT NULL COMMENT '申请人',
  `sqbm` varchar(1000) DEFAULT NULL COMMENT '申请部门',
  `sqrq` date DEFAULT NULL COMMENT '申请日期',
  `leave_type` varchar(40) DEFAULT NULL COMMENT '请假类型',
  `start_date` datetime DEFAULT NULL COMMENT '开始日期',
  `end_date` datetime DEFAULT NULL COMMENT '结束日期',
  `days` decimal(18,1) DEFAULT NULL COMMENT '请假天数',
  `reason` varchar(500) DEFAULT NULL COMMENT '请假事由',
  `xgfj` varchar(500) DEFAULT NULL COMMENT '相关附件',
  `process_instance_id` varchar(64) DEFAULT NULL COMMENT '流程实例ID',
  `create_by` varchar(64) DEFAULT NULL COMMENT '创建人',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_title` (`title`(191)),
  KEY `idx_urgency` (`urgency`),
  KEY `idx_process_no` (`processNo`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='请假申请流程数据';

-- ============================================================
-- PART 2. 综合办公全量安装（印章/车辆/司机/车辆保险）
--   字典重建（删后插，幂等） + 台账终态建表 + 菜单重建（固定ID）
-- ============================================================

-- 2.1 字典
DELETE FROM sys_dict_data WHERE dict_type IN ('oa_seal_type','oa_seal_status','oa_vehicle_type','oa_vehicle_status','oa_driver_status','oa_insurance_type','oa_insurance_status');
DELETE FROM sys_dict_type WHERE dict_type IN ('oa_seal_type','oa_seal_status','oa_vehicle_type','oa_vehicle_status','oa_driver_status','oa_insurance_type','oa_insurance_status');

INSERT INTO sys_dict_type (dict_name, dict_type, dict_category, status, create_by, create_time, remark) VALUES
('印章类型', 'oa_seal_type', 'system', '0', 'admin', sysdate(), '综合办公-印章类型'),
('印章状态', 'oa_seal_status', 'system', '0', 'admin', sysdate(), '综合办公-印章状态'),
('车辆类型', 'oa_vehicle_type', 'system', '0', 'admin', sysdate(), '综合办公-车辆类型'),
('车辆状态', 'oa_vehicle_status', 'system', '0', 'admin', sysdate(), '综合办公-车辆状态'),
('司机状态', 'oa_driver_status', 'system', '0', 'admin', sysdate(), '综合办公-司机状态'),
('保险类型', 'oa_insurance_type', 'system', '0', 'admin', sysdate(), '综合办公-保险类型'),
('保险状态', 'oa_insurance_status', 'system', '0', 'admin', sysdate(), '综合办公-保险状态');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time) VALUES
(1, '公章',       '1', 'oa_seal_type', '', 'primary', 'N', '0', 'admin', sysdate()),
(2, '合同专用章', '2', 'oa_seal_type', '', 'success', 'N', '0', 'admin', sysdate()),
(3, '财务专用章', '3', 'oa_seal_type', '', 'warning', 'N', '0', 'admin', sysdate()),
(4, '法人章',     '4', 'oa_seal_type', '', 'info',    'N', '0', 'admin', sysdate()),
(5, '部门章',     '5', 'oa_seal_type', '', 'info',    'N', '0', 'admin', sysdate()),
(6, '其他',       '6', 'oa_seal_type', '', 'info',    'N', '0', 'admin', sysdate()),
(1, '正常', '0', 'oa_seal_status', '', 'success', 'Y', '0', 'admin', sysdate()),
(2, '停用', '1', 'oa_seal_status', '', 'warning', 'N', '0', 'admin', sysdate()),
(3, '已注销', '2', 'oa_seal_status', '', 'danger', 'N', '0', 'admin', sysdate()),
(1, '轿车',     '1', 'oa_vehicle_type', '', 'primary', 'N', '0', 'admin', sysdate()),
(2, '商务车',   '2', 'oa_vehicle_type', '', 'success', 'N', '0', 'admin', sysdate()),
(3, '越野车',   '3', 'oa_vehicle_type', '', 'info',    'N', '0', 'admin', sysdate()),
(4, '客车',     '4', 'oa_vehicle_type', '', 'info',    'N', '0', 'admin', sysdate()),
(5, '货车',     '5', 'oa_vehicle_type', '', 'warning', 'N', '0', 'admin', sysdate()),
(6, '特种车辆', '6', 'oa_vehicle_type', '', 'warning', 'N', '0', 'admin', sysdate()),
(1, '可用',   '0', 'oa_vehicle_status', '', 'success', 'Y', '0', 'admin', sysdate()),
(2, '使用中', '1', 'oa_vehicle_status', '', 'primary', 'N', '0', 'admin', sysdate()),
(3, '维修中', '2', 'oa_vehicle_status', '', 'warning', 'N', '0', 'admin', sysdate()),
(4, '停用',   '3', 'oa_vehicle_status', '', 'info',    'N', '0', 'admin', sysdate()),
(5, '已报废', '4', 'oa_vehicle_status', '', 'danger',  'N', '0', 'admin', sysdate()),
(1, '在岗', '0', 'oa_driver_status', '', 'success', 'Y', '0', 'admin', sysdate()),
(2, '休假', '1', 'oa_driver_status', '', 'warning', 'N', '0', 'admin', sysdate()),
(3, '停用', '2', 'oa_driver_status', '', 'danger',  'N', '0', 'admin', sysdate()),
(1, '交强险',       '1', 'oa_insurance_type', '', 'primary', 'N', '0', 'admin', sysdate()),
(2, '商业险',       '2', 'oa_insurance_type', '', 'success', 'N', '0', 'admin', sysdate()),
(3, '车损险',       '3', 'oa_insurance_type', '', 'info',    'N', '0', 'admin', sysdate()),
(4, '第三者责任险', '4', 'oa_insurance_type', '', 'info',    'N', '0', 'admin', sysdate()),
(5, '座位险',       '5', 'oa_insurance_type', '', 'warning', 'N', '0', 'admin', sysdate()),
(6, '其他',         '6', 'oa_insurance_type', '', 'info',    'N', '0', 'admin', sysdate()),
(1, '有效',     '0', 'oa_insurance_status', '', 'success', 'Y', '0', 'admin', sysdate()),
(2, '即将到期', '1', 'oa_insurance_status', '', 'warning', 'N', '0', 'admin', sysdate()),
(3, '已过期',   '2', 'oa_insurance_status', '', 'danger',  'N', '0', 'admin', sysdate());

-- 2.2 台账终态建表（已应用 11-19 包的环境：表已存在则跳过，
--     后续 PART 3/4/5 负责把旧结构演进出终态）
CREATE TABLE IF NOT EXISTS biz_oa_seal (
  seal_id        bigint       NOT NULL AUTO_INCREMENT COMMENT '印章ID',
  seal_name      varchar(100) NOT NULL COMMENT '印章名称',
  seal_code      varchar(64)  DEFAULT NULL COMMENT '印章编号',
  seal_type      varchar(20)  DEFAULT NULL COMMENT '印章类型(oa_seal_type)',
  keeper_name    varchar(50)  DEFAULT NULL COMMENT '保管人',
  keeper_dept    varchar(100) DEFAULT NULL COMMENT '保管部门',
  keeper_phone   varchar(20)  DEFAULT NULL COMMENT '联系电话',
  keep_place     varchar(200) DEFAULT NULL COMMENT '存放地点',
  enable_date    date         DEFAULT NULL COMMENT '启用日期',
  status         char(1)      DEFAULT '0' COMMENT '状态(0正常 1停用 2已注销)',
  flow_instance_id varchar(64) DEFAULT NULL COMMENT '关联流程实例ID(预留)',
  attachment     varchar(1000) DEFAULT NULL COMMENT '附件',
  del_flag       char(1)      DEFAULT '0' COMMENT '删除标志(0存在 2删除)',
  create_by      varchar(64)  DEFAULT '' COMMENT '创建者',
  create_time    datetime     DEFAULT NULL COMMENT '创建时间',
  update_by      varchar(64)  DEFAULT '' COMMENT '更新者',
  update_time    datetime     DEFAULT NULL COMMENT '更新时间',
  remark         varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (seal_id),
  KEY idx_oa_seal_name (seal_name),
  KEY idx_oa_seal_type (seal_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='印章台账';

CREATE TABLE IF NOT EXISTS biz_oa_vehicle (
  vehicle_id      bigint       NOT NULL AUTO_INCREMENT COMMENT '车辆ID',
  vehicle_code    varchar(64)  DEFAULT NULL COMMENT '车辆编号',
  plate_no        varchar(32)  NOT NULL COMMENT '车牌号',
  vehicle_type    varchar(20)  DEFAULT NULL COMMENT '车辆类型(oa_vehicle_type)',
  vehicle_model   varchar(100) DEFAULT NULL COMMENT '品牌型号',
  vehicle_use     varchar(100) DEFAULT NULL COMMENT '使用用途',
  seat_count      int          DEFAULT NULL COMMENT '座位数',
  owner_dept      varchar(100) DEFAULT NULL COMMENT '所属部门',
  owner_dept_id   bigint       DEFAULT NULL COMMENT '所属部门ID(sys_dept.dept_id)',
  driver_name     varchar(50)  DEFAULT NULL COMMENT '默认驾驶员',
  driver_phone    varchar(20)  DEFAULT NULL COMMENT '驾驶员电话',
  license_no      varchar(64)  DEFAULT NULL COMMENT '行驶证号',
  purchase_date   date         DEFAULT NULL COMMENT '购置日期',
  inspect_expire  date         DEFAULT NULL COMMENT '年检到期日',
  insurance_expire date        DEFAULT NULL COMMENT '保险到期日',
  status          char(1)      DEFAULT '0' COMMENT '状态(0可用 1使用中 2维修中 3停用 4已报废)',
  flow_instance_id varchar(64) DEFAULT NULL COMMENT '关联流程实例ID(预留)',
  attachment      varchar(1000) DEFAULT NULL COMMENT '附件',
  del_flag        char(1)      DEFAULT '0' COMMENT '删除标志(0存在 2删除)',
  create_by       varchar(64)  DEFAULT '' COMMENT '创建者',
  create_time     datetime     DEFAULT NULL COMMENT '创建时间',
  update_by       varchar(64)  DEFAULT '' COMMENT '更新者',
  update_time     datetime     DEFAULT NULL COMMENT '更新时间',
  remark          varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (vehicle_id),
  UNIQUE KEY uk_oa_vehicle_plate (plate_no),
  KEY idx_oa_vehicle_type (vehicle_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='车辆台账';

CREATE TABLE IF NOT EXISTS biz_oa_driver (
  driver_id       bigint       NOT NULL AUTO_INCREMENT COMMENT '司机ID',
  driver_name     varchar(50)  NOT NULL COMMENT '司机姓名',
  phone           varchar(20)  DEFAULT NULL COMMENT '手机号',
  id_card         varchar(32)  DEFAULT NULL COMMENT '身份证号',
  license_no      varchar(64)  DEFAULT NULL COMMENT '驾驶证号',
  license_type    varchar(20)  DEFAULT NULL COMMENT '准驾车型',
  license_expire  date         DEFAULT NULL COMMENT '驾驶证有效期至',
  entry_date      date         DEFAULT NULL COMMENT '入职日期',
  owner_dept      varchar(100) DEFAULT NULL COMMENT '所属部门',
  driving_years   int          DEFAULT NULL COMMENT '驾龄(年)',
  status          char(1)      DEFAULT '0' COMMENT '状态(0在岗 1休假 2停用)',
  flow_instance_id varchar(64) DEFAULT NULL COMMENT '关联流程实例ID',
  attachment      varchar(1000) DEFAULT NULL COMMENT '附件',
  del_flag        char(1)      DEFAULT '0' COMMENT '删除标志(0存在 2删除)',
  create_by       varchar(64)  DEFAULT '' COMMENT '创建者',
  create_time     datetime     DEFAULT NULL COMMENT '创建时间',
  update_by       varchar(64)  DEFAULT '' COMMENT '更新者',
  update_time     datetime     DEFAULT NULL COMMENT '更新时间',
  remark          varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (driver_id),
  KEY idx_oa_driver_name (driver_name),
  KEY idx_oa_driver_instance (flow_instance_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='司机台账';

CREATE TABLE IF NOT EXISTS biz_oa_vehicle_insurance (
  insurance_id    bigint        NOT NULL AUTO_INCREMENT COMMENT '保险ID',
  policy_no       varchar(64)   DEFAULT NULL COMMENT '保单号',
  vehicle_id      bigint        DEFAULT NULL COMMENT '车辆ID',
  plate_no        varchar(32)   DEFAULT NULL COMMENT '车牌号',
  insurer         varchar(100)  DEFAULT NULL COMMENT '保险公司',
  start_date      date          DEFAULT NULL COMMENT '起保日期',
  end_date        date          DEFAULT NULL COMMENT '到期日期',
  premium         decimal(12,2) DEFAULT NULL COMMENT '保费(元)',
  contact_name    varchar(50)   DEFAULT NULL COMMENT '联系人',
  contact_phone   varchar(20)   DEFAULT NULL COMMENT '联系电话',
  status          char(1)       DEFAULT '0' COMMENT '状态(0有效 1即将到期 2已过期)',
  attachment      varchar(1000) DEFAULT NULL COMMENT '附件',
  del_flag        char(1)       DEFAULT '0' COMMENT '删除标志(0存在 2删除)',
  create_by       varchar(64)   DEFAULT '' COMMENT '创建者',
  create_time     datetime      DEFAULT NULL COMMENT '创建时间',
  update_by       varchar(64)   DEFAULT '' COMMENT '更新者',
  update_time     datetime      DEFAULT NULL COMMENT '更新时间',
  remark          varchar(500)  DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (insurance_id),
  KEY idx_oa_ins_policy (policy_no),
  KEY idx_oa_ins_plate (plate_no),
  KEY idx_oa_ins_end (end_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='车辆保险台账';

-- 2.3 菜单重建（固定ID 9064000~9064406）
--     保留 sys_role_menu 中仍指向有效菜单的授权，仅清理孤儿授权
DELETE FROM sys_menu WHERE menu_id BETWEEN 9064000 AND 9064499;

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(9064000, '综合办公', 0, 13, 'oa', NULL, NULL, 'Oa', 1, 0, 'M', '0', '0', NULL, 'office-building', 'admin', sysdate(), '综合办公目录');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(9064100, '印章管理', 9064000, 1, 'seal', 'oa/seal/index', NULL, 'OaSeal', 1, 0, 'C', '0', '0', 'oa:seal:list', 'shield', 'admin', sysdate(), '印章管理菜单'),
(9064200, '车辆管理', 9064000, 2, 'vehicle', 'oa/vehicle/index', NULL, 'OaVehicle', 1, 0, 'C', '0', '0', 'oa:vehicle:list', 'guide', 'admin', sysdate(), '车辆管理菜单'),
(9064300, '司机管理', 9064000, 3, 'driver', 'oa/driver/index', NULL, 'OaDriver', 1, 0, 'C', '0', '0', 'oa:driver:list', 'peoples', 'admin', sysdate(), '司机管理菜单'),
(9064400, '车辆保险管理', 9064000, 4, 'insurance', 'oa/insurance/index', NULL, 'OaInsurance', 1, 0, 'C', '0', '0', 'oa:insurance:list', 'documentation', 'admin', sysdate(), '车辆保险管理菜单');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(9064101, '印章查询', 9064100, 1, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:seal:query',  '#', 'admin', sysdate(), ''),
(9064102, '印章新增', 9064100, 2, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:seal:add',    '#', 'admin', sysdate(), ''),
(9064103, '印章修改', 9064100, 3, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:seal:edit',   '#', 'admin', sysdate(), ''),
(9064104, '印章删除', 9064100, 4, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:seal:remove', '#', 'admin', sysdate(), ''),
(9064105, '印章导出', 9064100, 5, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:seal:export', '#', 'admin', sysdate(), ''),
(9064106, '印章导入', 9064100, 6, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:seal:import', '#', 'admin', sysdate(), ''),
(9064201, '车辆查询', 9064200, 1, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:vehicle:query',  '#', 'admin', sysdate(), ''),
(9064202, '车辆新增', 9064200, 2, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:vehicle:add',    '#', 'admin', sysdate(), ''),
(9064203, '车辆修改', 9064200, 3, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:vehicle:edit',   '#', 'admin', sysdate(), ''),
(9064204, '车辆删除', 9064200, 4, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:vehicle:remove', '#', 'admin', sysdate(), ''),
(9064205, '车辆导出', 9064200, 5, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:vehicle:export', '#', 'admin', sysdate(), ''),
(9064206, '车辆导入', 9064200, 6, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:vehicle:import', '#', 'admin', sysdate(), ''),
(9064301, '司机查询', 9064300, 1, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:driver:query',  '#', 'admin', sysdate(), ''),
(9064302, '司机新增', 9064300, 2, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:driver:add',    '#', 'admin', sysdate(), ''),
(9064303, '司机修改', 9064300, 3, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:driver:edit',   '#', 'admin', sysdate(), ''),
(9064304, '司机删除', 9064300, 4, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:driver:remove', '#', 'admin', sysdate(), ''),
(9064305, '司机导出', 9064300, 5, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:driver:export', '#', 'admin', sysdate(), ''),
(9064306, '司机导入', 9064300, 6, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:driver:import', '#', 'admin', sysdate(), ''),
(9064401, '保险查询', 9064400, 1, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:insurance:query',  '#', 'admin', sysdate(), ''),
(9064402, '保险新增', 9064400, 2, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:insurance:add',    '#', 'admin', sysdate(), ''),
(9064403, '保险修改', 9064400, 3, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:insurance:edit',   '#', 'admin', sysdate(), ''),
(9064404, '保险删除', 9064400, 4, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:insurance:remove', '#', 'admin', sysdate(), ''),
(9064405, '保险导出', 9064400, 5, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:insurance:export', '#', 'admin', sysdate(), ''),
(9064406, '保险导入', 9064400, 6, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:insurance:import', '#', 'admin', sysdate(), '');

-- 清理指向已被重建删除且未重建的菜单ID的孤儿授权（固定29个ID已全部重建，不受影响）
DELETE FROM sys_role_menu
WHERE menu_id BETWEEN 9064000 AND 9064499
  AND menu_id NOT IN (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE menu_id BETWEEN 9064000 AND 9064499) t);

-- ============================================================
-- PART 3. 司机台账去「工号」（幂等化改造）
--   仅当 driver_no 列仍存在时：先备份再删列删索引
-- ============================================================
SET @col_driver_no := (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_oa_driver' AND COLUMN_NAME = 'driver_no'
);

SET @ddl := IF(@col_driver_no > 0,
    'CREATE TABLE IF NOT EXISTS biz_oa_driver_bak_20261123 AS SELECT driver_id, driver_name, driver_no, phone, owner_dept, del_flag FROM biz_oa_driver',
    'SELECT ''driver_no 不存在，跳过备份'' AS note');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @idx_driver_no := (
    SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_oa_driver' AND INDEX_NAME = 'idx_oa_driver_no'
);
SET @ddl := IF(@idx_driver_no > 0,
    'ALTER TABLE biz_oa_driver DROP INDEX idx_oa_driver_no',
    'SELECT ''idx_oa_driver_no 不存在，跳过'' AS note');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @ddl := IF(@col_driver_no > 0,
    'ALTER TABLE biz_oa_driver DROP COLUMN driver_no',
    'SELECT ''driver_no 不存在，跳过删列'' AS note');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 回滚参考（如需恢复）：
-- ALTER TABLE biz_oa_driver ADD COLUMN driver_no varchar(64) DEFAULT NULL COMMENT '工号' AFTER driver_name;
-- ALTER TABLE biz_oa_driver ADD KEY idx_oa_driver_no (driver_no);
-- UPDATE biz_oa_driver d JOIN biz_oa_driver_bak_20261123 b ON d.driver_id = b.driver_id SET d.driver_no = b.driver_no;

-- ============================================================
-- PART 4. 车辆保险台账调整（幂等化改造）
--   4A. 保单号放开为可空（MODIFY 同定义重复执行无副作用）
--   4B. 精简字段：投保单号/保险类型/保额 仅在仍存在时备份并删除
-- ============================================================

-- 4A. 保单号可空
ALTER TABLE biz_oa_vehicle_insurance
    MODIFY COLUMN policy_no varchar(64) DEFAULT NULL COMMENT '保单号';

-- 4B. 备份将被移除的字段（按仍存在的列动态生成备份语句；备份表已存在则不再覆盖）
SET @c_ins_no   := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_oa_vehicle_insurance' AND COLUMN_NAME = 'insurance_no');
SET @c_ins_type := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_oa_vehicle_insurance' AND COLUMN_NAME = 'insurance_type');
SET @c_ins_amt  := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_oa_vehicle_insurance' AND COLUMN_NAME = 'insured_amount');

SET @ddl := IF(@c_ins_no + @c_ins_type + @c_ins_amt > 0,
    CONCAT('CREATE TABLE IF NOT EXISTS biz_oa_vehicle_insurance_bak_20261123 AS SELECT insurance_id, policy_no',
           IF(@c_ins_no   > 0, ', insurance_no',   ''),
           IF(@c_ins_type > 0, ', insurance_type', ''),
           IF(@c_ins_amt  > 0, ', insured_amount', ''),
           ' FROM biz_oa_vehicle_insurance'),
    'SELECT ''保险精简字段均已移除，跳过备份'' AS note');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @ddl := IF(@c_ins_no > 0, 'ALTER TABLE biz_oa_vehicle_insurance DROP COLUMN insurance_no', 'SELECT ''insurance_no 已移除'' AS note');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @ddl := IF(@c_ins_type > 0, 'ALTER TABLE biz_oa_vehicle_insurance DROP COLUMN insurance_type', 'SELECT ''insurance_type 已移除'' AS note');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @ddl := IF(@c_ins_amt > 0, 'ALTER TABLE biz_oa_vehicle_insurance DROP COLUMN insured_amount', 'SELECT ''insured_amount 已移除'' AS note');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 回滚参考：
-- ALTER TABLE biz_oa_vehicle_insurance
--     ADD COLUMN insurance_no   varchar(64)   DEFAULT NULL COMMENT '投保单号',
--     ADD COLUMN insurance_type varchar(20)   DEFAULT NULL COMMENT '保险类型(oa_insurance_type)',
--     ADD COLUMN insured_amount decimal(14,2) DEFAULT NULL COMMENT '保额(元)';
-- UPDATE biz_oa_vehicle_insurance t JOIN biz_oa_vehicle_insurance_bak_20261123 b ON b.insurance_id = t.insurance_id
--   SET t.insurance_no=b.insurance_no, t.insurance_type=b.insurance_type, t.insured_amount=b.insured_amount;

-- ============================================================
-- PART 5. 车辆台账「所属部门」新增 owner_dept_id（幂等化改造）
-- ============================================================
SET @col_owner_dept := (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_oa_vehicle' AND COLUMN_NAME = 'owner_dept_id'
);
SET @ddl := IF(@col_owner_dept = 0,
    'ALTER TABLE biz_oa_vehicle ADD COLUMN owner_dept_id bigint DEFAULT NULL COMMENT ''所属部门ID(sys_dept.dept_id)'' AFTER owner_dept',
    'SELECT ''owner_dept_id 已存在，跳过'' AS note');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 存量回填（仅填空值，幂等）
UPDATE biz_oa_vehicle v
JOIN sys_dept d ON TRIM(v.owner_dept) COLLATE utf8mb4_general_ci = d.dept_name COLLATE utf8mb4_general_ci AND d.del_flag = '0'
SET v.owner_dept_id = d.dept_id
WHERE v.owner_dept IS NOT NULL AND v.owner_dept <> '' AND v.owner_dept_id IS NULL;

-- 校验：名称无法唯一匹配部门的记录（需人工处理）
SELECT v.vehicle_id, v.plate_no, v.owner_dept,
       (SELECT COUNT(*) FROM sys_dept d WHERE TRIM(v.owner_dept) COLLATE utf8mb4_general_ci = d.dept_name COLLATE utf8mb4_general_ci AND d.del_flag = '0') AS match_cnt
FROM biz_oa_vehicle v
WHERE v.del_flag = '0' AND v.owner_dept IS NOT NULL AND v.owner_dept <> '' AND v.owner_dept_id IS NULL;

-- ============================================================
-- PART 6. 仓库管理：物料计价参考成本价 + 库存金额查看权限
-- ============================================================

-- 6.1 wms_material.cost_price
SET @col_exists := (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wms_material'
      AND COLUMN_NAME = 'cost_price'
);
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE wms_material ADD COLUMN cost_price DECIMAL(18,2) NULL DEFAULT NULL COMMENT ''计价参考成本价（不含税，入库计价兜底，非采购价/销售价）'' AFTER is_batch_manage',
    'SELECT ''cost_price 已存在，跳过'' AS note');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 6.2 库存金额查看权限点（挂在「库存查询」菜单下，排序 4）
SET @inv_menu_id := (SELECT menu_id FROM sys_menu WHERE perms = 'wms:inventory:list' LIMIT 1);
SET @perm_exists := (SELECT COUNT(*) FROM sys_menu WHERE perms = 'wms:inventory:amount');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame,
                      is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '库存金额查看', @inv_menu_id, 4, '', '', '', '', 1, 0, 'F', '0', '0',
       'wms:inventory:amount', '#', 'admin', sysdate(),
       '金额为敏感数据，单独授权；不授予则库存列表不返回金额字段'
FROM DUAL
WHERE @perm_exists = 0 AND @inv_menu_id IS NOT NULL;

-- 授予超级管理员（role_id=1）
SET @new_perm_id := (SELECT menu_id FROM sys_menu WHERE perms = 'wms:inventory:amount' LIMIT 1);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, @new_perm_id FROM DUAL
WHERE @new_perm_id IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id = 1 AND menu_id = @new_perm_id);

-- ============================================================
-- PART 7. 集成绑定口径调整：外部平台用户绑定到 sys_user
-- ============================================================
-- 7.1 新增 user_id 列
SET @col_exists := (
  SELECT COUNT(*) FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE()
     AND TABLE_NAME = 'integration_user_binding'
     AND COLUMN_NAME = 'user_id'
);
SET @ddl := IF(@col_exists = 0,
  'ALTER TABLE `integration_user_binding` ADD COLUMN `user_id` BIGINT DEFAULT NULL COMMENT ''平台组织用户ID(sys_user.user_id，绑定权威对象)'' AFTER `employee_id`',
  'SELECT ''user_id 已存在，跳过'' AS result');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 7.2 存量迁移：按档案关联回填 user_id（仅填空值，幂等）
UPDATE integration_user_binding b
JOIN biz_hr_employee e ON b.employee_id = e.employee_id AND e.user_id IS NOT NULL
SET b.user_id = e.user_id
WHERE b.user_id IS NULL AND b.employee_id IS NOT NULL;

-- 7.3 唯一索引迁移 uk_connector_employee -> uk_connector_user_id
SET @old_idx := (
  SELECT COUNT(*) FROM information_schema.STATISTICS
   WHERE TABLE_SCHEMA = DATABASE()
     AND TABLE_NAME = 'integration_user_binding'
     AND INDEX_NAME = 'uk_connector_employee'
);
SET @ddl := IF(@old_idx > 0,
  'ALTER TABLE `integration_user_binding` DROP INDEX `uk_connector_employee`',
  'SELECT ''uk_connector_employee 不存在，跳过删除'' AS result');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @new_idx := (
  SELECT COUNT(*) FROM information_schema.STATISTICS
   WHERE TABLE_SCHEMA = DATABASE()
     AND TABLE_NAME = 'integration_user_binding'
     AND INDEX_NAME = 'uk_connector_user_id'
);
SET @ddl := IF(@new_idx = 0,
  'ALTER TABLE `integration_user_binding` ADD UNIQUE KEY `uk_connector_user_id` (`connector_type`, `user_id`)',
  'SELECT ''uk_connector_user_id 已存在，跳过'' AS result');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 7.4 自检：不应存在同一用户被同一连接器多个外部账号绑定
SELECT connector_type, user_id, COUNT(*) AS cnt
FROM integration_user_binding
WHERE user_id IS NOT NULL
GROUP BY connector_type, user_id
HAVING COUNT(*) > 1;

-- ============================================================
-- PART 8. AI 菜单直达：导航框架 + 116 条核心意图
-- ============================================================

-- 8.1 意图表
CREATE TABLE IF NOT EXISTS ai_nav_intent (
  intent_id    BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  intent_key   VARCHAR(64)  NOT NULL                COMMENT '意图标识（LLM选择用，唯一）',
  menu_id      BIGINT       NOT NULL                COMMENT '目标菜单ID（sys_menu.menu_id），路径由服务端计算',
  module_code  VARCHAR(32)  NOT NULL                COMMENT '模块编码（wms/dms/qms/pms/mms/mk/hr/safety/bid/fin/flow/ai），两级路由用',
  title        VARCHAR(100) NOT NULL                COMMENT '展示名称，如 入库单管理',
  aliases      VARCHAR(500) DEFAULT ''              COMMENT '别名/同义词，英文逗号分隔（规则命中用，需按客户口语补）',
  examples     VARCHAR(500) DEFAULT ''              COMMENT '示例问句，英文逗号分隔（给LLM做语义参考）',
  nav_query    VARCHAR(300) DEFAULT ''              COMMENT '跳转附加参数JSON，如 {"status":"0"}；页面未适配时为null',
  doc_id       BIGINT       DEFAULT NULL            COMMENT '绑定的知识文档ID（P2 文档直连，优先于语义路由）',
  sort_no      INT          DEFAULT 0               COMMENT '排序权重，越大越优先',
  status       CHAR(1)      DEFAULT '0'             COMMENT '状态（0正常 1停用）',
  create_by    VARCHAR(64)  DEFAULT '',
  create_time  DATETIME     DEFAULT CURRENT_TIMESTAMP,
  update_by    VARCHAR(64)  DEFAULT '',
  update_time  DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (intent_id),
  UNIQUE KEY uk_intent_key (intent_key),
  KEY idx_module (module_code),
  KEY idx_menu (menu_id),
  KEY idx_doc (doc_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='AI导航意图表：用户问题 → 系统功能菜单';

-- 8.2 知识文档关联功能入口字段
DROP PROCEDURE IF EXISTS add_nav_menu_id_to_knowledge_doc;
DELIMITER $$
CREATE PROCEDURE add_nav_menu_id_to_knowledge_doc()
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'ai_knowledge_doc'
      AND COLUMN_NAME = 'nav_menu_id'
  ) THEN
    ALTER TABLE ai_knowledge_doc
      ADD COLUMN nav_menu_id BIGINT DEFAULT NULL
      COMMENT '关联功能入口菜单ID（sys_menu.menu_id），问答命中该文档时直接给出入口';
  END IF;
END$$
DELIMITER ;
CALL add_nav_menu_id_to_knowledge_doc();
DROP PROCEDURE IF EXISTS add_nav_menu_id_to_knowledge_doc;

-- 8.3 配置开关
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT 'AI导航开关', 'ai.nav.enabled', 'true', 'Y', 'admin', NOW(),
       'AI问答后是否在答案下方显示可点击的系统功能入口'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'ai.nav.enabled');

-- 8.4 「菜单直达配置」菜单与按钮权限
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache,
                      menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '菜单直达配置', 905788, 8, 'nav', 'ai/nav/index', 1, 0,
       'C', '0', '0', 'ai:nav:list', 'guide', 'admin', NOW(),
       '维护「问题→系统菜单」意图：别名、示例问句、关联知识文档'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path = 'nav' AND parent_id = 905788);

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache,
                      menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '菜单直达查询', m.menu_id, 1, '', NULL, 1, 0, 'F', '0', '0', 'ai:nav:query', '#', 'admin', NOW(), ''
FROM sys_menu m
WHERE m.path = 'nav' AND m.parent_id = 905788
  AND NOT EXISTS (SELECT 1 FROM sys_menu x WHERE x.perms = 'ai:nav:query');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache,
                      menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '菜单直达新增', m.menu_id, 2, '', NULL, 1, 0, 'F', '0', '0', 'ai:nav:add', '#', 'admin', NOW(), ''
FROM sys_menu m
WHERE m.path = 'nav' AND m.parent_id = 905788
  AND NOT EXISTS (SELECT 1 FROM sys_menu x WHERE x.perms = 'ai:nav:add');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache,
                      menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '菜单直达修改', m.menu_id, 3, '', NULL, 1, 0, 'F', '0', '0', 'ai:nav:edit', '#', 'admin', NOW(), ''
FROM sys_menu m
WHERE m.path = 'nav' AND m.parent_id = 905788
  AND NOT EXISTS (SELECT 1 FROM sys_menu x WHERE x.perms = 'ai:nav:edit');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache,
                      menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '菜单直达删除', m.menu_id, 4, '', NULL, 1, 0, 'F', '0', '0', 'ai:nav:remove', '#', 'admin', NOW(), ''
FROM sys_menu m
WHERE m.path = 'nav' AND m.parent_id = 905788
  AND NOT EXISTS (SELECT 1 FROM sys_menu x WHERE x.perms = 'ai:nav:remove');

-- 知识文档「关联功能入口」修改权限
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache,
                      menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '关联功能入口', 905794, 5, '', NULL, 1, 0, 'F', '0', '0', 'ai:knowledge:nav', '#', 'admin', NOW(),
       '为知识文档设置关联的系统功能入口'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'ai:knowledge:nav');

-- 管理员角色直接授予新菜单权限
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, x.menu_id FROM sys_menu x
WHERE x.perms IN ('ai:nav:query','ai:nav:add','ai:nav:edit','ai:nav:remove','ai:knowledge:nav')
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = 1 AND rm.menu_id = x.menu_id);

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, x.menu_id FROM sys_menu x
WHERE x.path = 'nav' AND x.parent_id = 905788
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = 1 AND rm.menu_id = x.menu_id);

-- 8.5 问答/数据查询历史增加导航入口字段
DROP PROCEDURE IF EXISTS add_nav_actions_to_qa_history;
DELIMITER $$
CREATE PROCEDURE add_nav_actions_to_qa_history()
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'ai_qa_history'
      AND COLUMN_NAME = 'nav_actions_json'
  ) THEN
    ALTER TABLE ai_qa_history
      ADD COLUMN nav_actions_json VARCHAR(2000) DEFAULT ''
      COMMENT 'AI导航入口JSON（历史回放可点击）';
  END IF;
END$$
DELIMITER ;
CALL add_nav_actions_to_qa_history();
DROP PROCEDURE IF EXISTS add_nav_actions_to_qa_history;

DROP PROCEDURE IF EXISTS add_nav_actions_to_nlq_history;
DELIMITER $$
CREATE PROCEDURE add_nav_actions_to_nlq_history()
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'ai_nlq_history'
      AND COLUMN_NAME = 'nav_actions_json'
  ) THEN
    ALTER TABLE ai_nlq_history
      ADD COLUMN nav_actions_json VARCHAR(2000) DEFAULT ''
      COMMENT 'AI导航入口JSON（历史回放可点击）';
  END IF;
END$$
DELIMITER ;
CALL add_nav_actions_to_nlq_history();
DROP PROCEDURE IF EXISTS add_nav_actions_to_nlq_history;

-- 8.6 核心 116 条意图（ON DUPLICATE KEY UPDATE，幂等）
INSERT INTO ai_nav_intent
(intent_key, menu_id, module_code, title, aliases, examples, sort_no, status) VALUES

-- ==================== 仓储管理 wms ====================
('wms_2010', 2010, 'wms', '物料管理', '物料,物料档案,物料编码,物料新增,建物料', '怎么新增物料,物料档案在哪维护,物料编码在哪', 20, '0'),
('wms_2020', 2020, 'wms', '供应商管理', '供应商,供货商,供应商档案', '供应商在哪维护,怎么新增供应商', 19, '0'),
('wms_2030', 2030, 'wms', '仓库管理', '仓库,库房,仓库档案', '仓库在哪维护,怎么建仓库', 18, '0'),
('wms_2060', 2060, 'wms', '入库单管理', '入库,入库单,收货,收货单,到货登记,收料,验收入库', '入库单在哪里录入,怎么收货入库,收料在哪登记', 17, '0'),
('wms_2070', 2070, 'wms', '出库单管理', '出库,出库单,发货,领料出库,发料', '出库单在哪录,怎么发货出库,出库怎么操作', 16, '0'),
('wms_2080', 2080, 'wms', '库存查询', '库存,存货,库存查询,还有多少料,结存,现存量,库存量', '查库存,某个物料还有多少库存,库存还有多少', 15, '0'),
('wms_2081', 2081, 'wms', '库存流水', '库存流水,出入库流水,库存变动,流水', '库存流水在哪看,怎么查出入库记录', 14, '0'),
('wms_2120', 2120, 'wms', '库存预警', '库存预警,缺料,积压,临期,库存不足', '哪里看库存预警,缺料在哪查', 13, '0'),
('wms_2090', 2090, 'wms', '盘点任务', '盘点,盘库,清点,盘点单', '怎么发起盘点,盘点任务在哪', 12, '0'),
('wms_2100', 2100, 'wms', '移库管理', '移库,调库,库位转移', '移库单在哪录,怎么做移库', 11, '0'),

-- ==================== 设备管理 dms ====================
('dms_3020', 3020, 'dms', '设备台账', '设备台账,设备档案,设备列表,设备信息,机台', '设备台账在哪,怎么查设备信息,机台档案在哪', 20, '0'),
('dms_3040', 3040, 'dms', '工单列表', '工单,维修工单,报修单,故障工单,维修,报修', '工单在哪看,怎么报修,维修工单在哪', 19, '0'),
('dms_3050', 3050, 'dms', 'PM计划', 'PM计划,保养计划,维保计划,保养,点检计划', '保养计划在哪,PM计划怎么建', 18, '0'),
('dms_3070', 3070, 'dms', '点检任务', '点检,点检任务,日常点检', '点检任务在哪,怎么做点检', 17, '0'),
('dms_3060', 3060, 'dms', '巡检路线', '巡检,巡检路线,巡检点', '巡检路线在哪配,怎么巡检', 16, '0'),
('dms_3105', 3105, 'dms', '备件主数据', '备件,备件档案,备件主数据', '备件档案在哪维护,备件怎么建', 15, '0'),
('dms_3121', 3121, 'dms', '备件库存台账', '备件库存,备件台账,备件还有多少', '备件库存怎么查,备件还剩多少', 14, '0'),
('dms_3128', 3128, 'dms', '备件预警', '备件预警,备件不足,备件缺货', '备件预警在哪看', 13, '0'),
('dms_3100', 3100, 'dms', '维修知识库', '维修知识,维修手册,故障库,维修案例', '维修知识库在哪,故障案例怎么查', 12, '0'),

-- ==================== 营销管理 mk ====================
('mk_4010', 4010, 'mk', '客户管理', '客户,客户档案,客户列表,客户信息', '客户在哪维护,怎么新增客户', 20, '0'),
('mk_4040', 4040, 'mk', '线索列表', '线索,销售线索,商机线索', '线索在哪看,怎么录线索', 19, '0'),
('mk_4060', 4060, 'mk', '商机列表', '商机,销售机会,项目机会', '商机在哪看,怎么做商机管理', 18, '0'),
('mk_4090', 4090, 'mk', '合同管理', '合同,销售合同,合同台账', '合同在哪录,销售合同怎么建', 17, '0'),
('mk_4100', 4100, 'mk', '订单管理', '订单,销售订单,订货', '销售订单在哪录,怎么下单', 16, '0'),
('mk_4110', 4110, 'mk', '回款管理', '回款,收款,应收,回款登记', '回款怎么登记,客户回款在哪查', 15, '0'),
('mk_4488', 4488, 'mk', '发货管理', '发货,出货,发货单', '发货在哪操作,怎么发货', 14, '0'),
('mk_4158', 4158, 'mk', '订单退货', '退货,销售退货,退单', '销售退货在哪录', 13, '0'),
('mk_905887', 905887, 'mk', '招标公告库', '招标,招标公告,招标信息,投标机会', '招标公告在哪看,哪里能看到招标信息', 12, '0'),
('mk_905888', 905888, 'mk', '投标项目台账', '投标项目,投标台账,投标登记', '投标项目在哪登记,投标台账怎么建', 11, '0'),

-- ==================== 采购管理 pms ====================
('pms_4419', 4419, 'pms', '采购申请', '采购申请,采购需求,申购单,申请采购,申购', '采购申请怎么提,怎么申购', 20, '0'),
('pms_4418', 4418, 'pms', '采购计划', '采购计划,需求计划', '采购计划在哪编', 19, '0'),
('pms_4486', 4486, 'pms', '询比价管理', '询价,比价,询比价,询价单', '询价单在哪发,怎么做比价', 18, '0'),
('pms_4428', 4428, 'pms', '采购合同', '采购合同,采购协议', '采购合同在哪录', 17, '0'),
('pms_4434', 4434, 'pms', '采购订单', '采购订单,采购单,下单给供应商', '采购订单在哪下', 16, '0'),
('pms_4442', 4442, 'pms', '收货验收', '收货,验收,到货验收,收货单', '采购收货在哪操作,怎么验收', 15, '0'),
('pms_4448', 4448, 'pms', '退货管理', '采购退货,退货给供应商,退料', '采购退货怎么操作', 14, '0'),
('pms_4393', 4393, 'pms', '供应商信息', '供应商,供应商档案,供应商维护', '供应商档案在哪维护', 13, '0'),

-- ==================== 产品设计 pdm ====================
('pdm_11100', 11100, 'pdm', '产品档案', '产品,产品档案,产品信息,产品资料', '产品档案在哪维护,怎么建产品', 20, '0'),
('pdm_11400', 11400, 'pdm', '设计方案', '设计方案,产品设计,设计文档', '设计方案在哪看', 19, '0'),
('pdm_11410', 11410, 'pdm', '图纸文件', '图纸,图纸文件,图档', '图纸在哪上传,图纸文件怎么管', 18, '0'),
('pdm_11420', 11420, 'pdm', '设计BOM', '设计BOM,产品BOM,EBOM,BOM', '设计BOM在哪维护,产品BOM怎么建', 17, '0'),
('pdm_11430', 11430, 'pdm', '技术变更', '技术变更,ECN,变更单,工程变更', '技术变更怎么提,变更单在哪', 16, '0'),

-- ==================== 安全生产 safety ====================
('safety_4678', 4678, 'safety', '隐患管理', '隐患,隐患排查,安全隐患,隐患上报', '隐患怎么上报,隐患排查在哪', 20, '0'),
('safety_4672', 4672, 'safety', '风险点管理', '风险点,风险辨识,风险分级', '风险点在哪维护', 19, '0'),
('safety_4686', 4686, 'safety', '排查任务', '排查任务,检查任务,隐患排查任务', '排查任务在哪看', 18, '0'),
('safety_4692', 4692, 'safety', '培训计划', '培训计划,安全培训,培训安排', '安全培训计划怎么建', 17, '0'),
('safety_4697', 4697, 'safety', '培训记录', '培训记录,安全培训记录,培训档案', '培训记录在哪看', 16, '0'),
('safety_4852', 4852, 'safety', '课程管理', '课程,培训课程,安全课程', '培训课程在哪维护', 15, '0'),
('safety_4661', 4661, 'safety', '特种设备', '特种设备,特种设备台账', '特种设备台账在哪', 14, '0'),
('safety_4666', 4666, 'safety', '危化品台账', '危化品,危险化学品,危化品台账', '危化品台账在哪', 13, '0'),
('safety_4703', 4703, 'safety', '应急预案', '应急预案,应急方案,预案', '应急预案在哪看', 12, '0'),
('safety_4713', 4713, 'safety', '演练记录', '演练,应急演练,演练记录', '演练记录在哪录', 11, '0'),
('safety_4718', 4718, 'safety', '事故管理', '事故,安全事故,事故上报,事故记录', '事故怎么上报,事故记录在哪', 10, '0'),

-- ==================== 质量管理 qms ====================
('qms_4758', 4758, 'qms', '检验任务', '检验,检验任务,质检,报检,检验单', '检验任务在哪看,怎么做检验', 20, '0'),
('qms_4766', 4766, 'qms', 'NCR台账', 'NCR,不合格品,不良品,不合格', '不合格品在哪录,NCR怎么处理', 19, '0'),
('qms_4780', 4780, 'qms', 'CAPA台账', 'CAPA,纠正措施,预防措施,整改', 'CAPA在哪提,纠正措施怎么跟', 18, '0'),
('qms_4801', 4801, 'qms', '客诉台账', '客诉,客户投诉,投诉,客户抱怨', '客户投诉在哪录,客诉怎么处理', 17, '0'),
('qms_4729', 4729, 'qms', '检验标准库', '检验标准,质量标准,检验规范,标准库', '检验标准在哪维护', 16, '0'),
('qms_4741', 4741, 'qms', '量检具台账', '量检具,检具,计量器具,量具', '量检具台账在哪,检具怎么管', 15, '0'),
('qms_4834', 4834, 'qms', '追溯查询', '追溯,质量追溯,批次追溯,追溯查询', '质量追溯怎么查,批次追溯在哪', 14, '0'),
('qms_4815', 4815, 'qms', '质量文档', '质量文档,质量文件,体系文件', '质量文档在哪看', 13, '0'),
('qms_4821', 4821, 'qms', '内部审核', '内审,内部审核,审核计划', '内部审核在哪做', 12, '0'),

-- ==================== 财务管理 fin ====================
('fin_905940', 905940, 'fin', '往来单位管理', '往来单位,客户档案,供应商档案,往来档案,往来', '往来单位在哪维护,客户档案怎么建', 20, '0'),
('fin_905987', 905987, 'fin', '总账凭证', '凭证,记账凭证,总账,录凭证', '凭证在哪录,记账凭证怎么填', 19, '0'),
('fin_905969', 905969, 'fin', '应收管理', '应收,应收账款,应收单', '应收在哪看,应收账款怎么管', 18, '0'),
('fin_905960', 905960, 'fin', '应付管理', '应付,应付账款,付款,应付单', '应付在哪看,付款怎么登记', 17, '0'),
('fin_905953', 905953, 'fin', '成本台账', '成本,成本核算,成本台账', '成本在哪核算', 16, '0'),
('fin_906120', 906120, 'fin', '资金账户', '资金,资金账户,银行账户,账户', '资金账户在哪维护', 15, '0'),
('fin_906122', 906122, 'fin', '资金流水', '资金流水,收支流水,收付款流水', '资金流水在哪查', 14, '0'),
('fin_9063055', 9063055, 'fin', '资产负债表', '资产负债表', '资产负债表在哪看', 13, '0'),
('fin_9063056', 9063056, 'fin', '利润表', '利润表,损益表', '利润表在哪看', 12, '0'),
('fin_9063057', 9063057, 'fin', '现金流量表', '现金流量表,现金流', '现金流量表在哪看', 11, '0'),
('fin_906007', 906007, 'fin', '期末结账', '结账,期末结账,月结,关账', '期末结账怎么操作,月结在哪做', 10, '0'),

-- ==================== 人力资源 hr ====================
('hr_905550', 905550, 'hr', '员工档案', '员工,员工档案,花名册,人员档案', '员工档案在哪维护,怎么看花名册', 20, '0'),
('hr_905556', 905556, 'hr', '入职管理', '入职,入职办理,新员工入职', '入职怎么办,新员工怎么录', 19, '0'),
('hr_905571', 905571, 'hr', '离职管理', '离职,离职办理,辞退', '离职怎么办理', 18, '0'),
('hr_905596', 905596, 'hr', '请假管理', '请假,请假单,休假,请假申请', '请假在哪申请,怎么提请假', 17, '0'),
('hr_905601', 905601, 'hr', '加班管理', '加班,加班申请,加班单', '加班怎么申请', 16, '0'),
('hr_905769', 905769, 'hr', '出差申请', '出差,出差申请,差旅', '出差怎么申请', 15, '0'),
('hr_905581', 905581, 'hr', '班次管理', '班次,排班班次,上班时间', '班次在哪配', 14, '0'),
('hr_905586', 905586, 'hr', '排班管理', '排班,排班表,班组排班', '排班在哪做,排班表怎么排', 13, '0'),
('hr_905591', 905591, 'hr', '考勤记录', '考勤,考勤记录,打卡记录,出勤', '考勤记录在哪查', 12, '0'),
('hr_905606', 905606, 'hr', '考勤月报', '考勤月报,月度考勤,考勤汇总', '考勤月报在哪生成', 11, '0'),
('hr_905621', 905621, 'hr', '定薪调薪', '调薪,定薪,薪资调整,涨薪', '调薪怎么操作', 10, '0'),
('hr_905641', 905641, 'hr', '社保公积金', '社保,公积金,五险一金', '社保怎么交,公积金在哪看', 9, '0'),

-- ==================== 生产管控 mms ====================
('mms_5090', 5090, 'mms', '工单管理', '工单,生产工单,制造工单,生产订单', '生产工单在哪看,怎么下工单', 20, '0'),
('mms_5195', 5195, 'mms', '派工管理', '派工,派工单,任务分配,派活', '派工在哪操作,任务怎么分', 19, '0'),
('mms_5080', 5080, 'mms', '齐套管理', '齐套,齐套检查,备料齐套', '齐套怎么检查', 18, '0'),
('mms_5100', 5100, 'mms', '领料管理', '领料,领料单,生产领料', '生产领料怎么操作,领料单在哪', 17, '0'),
('mms_5110', 5110, 'mms', '退料管理', '退料,生产退料,退料单', '生产退料怎么操作', 16, '0'),
('mms_5130', 5130, 'mms', '质量检验', '检验,生产检验,工序检验', '生产检验在哪做', 15, '0'),
('mms_5140', 5140, 'mms', '异常管理', '异常,生产异常,异常上报', '生产异常怎么上报', 14, '0'),
('mms_5200', 5200, 'mms', '停机记录', '停机,停机记录,设备停机', '停机记录在哪录', 13, '0'),
('mms_5150', 5150, 'mms', '完工入库', '完工入库,产成品入库,完工报工', '完工入库怎么操作', 12, '0'),
('mms_5010', 5010, 'mms', 'BOM管理', 'BOM,物料清单', 'BOM在哪维护,物料清单怎么建', 11, '0'),
('mms_5020', 5020, 'mms', '工艺路线', '工艺,工艺路线,工艺流程', '工艺路线在哪维护', 10, '0'),
('mms_5070', 5070, 'mms', '主生产计划', '主生产计划,MPS,生产计划', '主生产计划在哪编', 9, '0'),

-- ==================== 流程中心 flow ====================
('flow_905825', 905825, 'flow', '流程发起', '发起流程,提流程,提审批,申请审批,审批流程,提申请,走流程', '怎么发起请假流程,审批怎么提交,我要提单', 20, '0'),
('flow_905826', 905826, 'flow', '待办流程', '待办,待办任务,我的待办,待审批', '待办在哪看,我的待办在哪', 19, '0'),
('flow_905827', 905827, 'flow', '我的请求', '我的申请,我发起的,我的流程,我的请求', '我提的单在哪看,我的申请在哪', 18, '0'),
('flow_905853', 905853, 'flow', '流程查询', '流程查询,查流程,流程跟踪', '流程进度怎么查', 17, '0'),

-- ==================== 综合办公 oa ====================
('oa_9064100', 9064100, 'oa', '印章管理', '印章,用印,公章', '印章怎么申请,用印在哪提', 20, '0'),
('oa_9064200', 9064200, 'oa', '车辆管理', '车辆,用车,车辆管理,派车', '用车怎么申请,车辆在哪管', 19, '0'),
('oa_9064300', 9064300, 'oa', '司机管理', '司机,驾驶员', '司机在哪维护', 18, '0'),
('oa_9064400', 9064400, 'oa', '车辆保险管理', '车辆保险,保险到期,车险', '车辆保险在哪看', 17, '0'),

-- ==================== 决策支持 bi ====================
('bi_9062264', 9063032, 'bi', '决策驾驶舱', '驾驶舱,决策看板,经营看板,总览', '决策驾驶舱在哪', 20, '0'),
('bi_9063013', 9063040, 'bi', '销售看板', '销售看板,销售分析', '销售看板在哪', 19, '0'),
('bi_9063014', 9063041, 'bi', '采购看板', '采购看板,采购分析', '采购看板在哪', 18, '0'),
('bi_9063015', 9063042, 'bi', '生产看板', '生产看板,生产分析', '生产看板在哪', 17, '0'),
('bi_9063016', 9063043, 'bi', '库存看板', '库存看板,库存分析', '库存看板在哪', 16, '0'),
('bi_9063017', 9063044, 'bi', '质量看板', '质量看板,质量分析', '质量看板在哪', 15, '0'),
('bi_9063022', 9063046, 'bi', '设备看板', '设备看板,设备分析', '设备看板在哪', 14, '0'),

-- ==================== AI中心 ai ====================
('ai_905802', 905802, 'ai', '智能查询', '智能查询,自然语言查询,问数据,AI查数', '怎么用AI查数据,智能查询在哪', 20, '0'),
('ai_905810', 905810, 'ai', '知识问答', '知识问答,AI问答,问知识库', '知识问答在哪,怎么问AI', 19, '0'),
('ai_905794', 905794, 'ai', '知识文档管理', '知识文档,知识库,文档上传,上传文档', '知识库文档在哪上传', 18, '0'),
('ai_9064621', 9064621, 'ai', '菜单直达配置', '菜单直达,功能入口配置,导航配置', '菜单直达在哪配', 17, '0')

ON DUPLICATE KEY UPDATE
  menu_id     = VALUES(menu_id),
  module_code = VALUES(module_code),
  title       = VALUES(title),
  aliases     = VALUES(aliases),
  examples    = VALUES(examples),
  sort_no     = VALUES(sort_no),
  status      = VALUES(status);

-- 8.7 修正：ai_9064621 意图回填「菜单直达配置」真实 menu_id（菜单为自增ID，非9064621）
UPDATE ai_nav_intent i
JOIN sys_menu m ON m.parent_id = 905788 AND m.path = 'nav' AND m.menu_type = 'C'
SET i.menu_id = m.menu_id
WHERE i.intent_key = 'ai_9064621' AND i.menu_id <> m.menu_id;

-- ============================================================
-- PART 9. EDOP × WorkBuddy 连接器全量幂等安装
--   （授权表 + 授权菜单 + MCP 只读服务账号 + 12 权限点授权）
-- ============================================================

-- 9.1 逐用户授权表
CREATE TABLE IF NOT EXISTS `edop_connector_grant` (
  `grant_id`         BIGINT(20)   NOT NULL AUTO_INCREMENT COMMENT '授权ID',
  `user_id`          BIGINT(20)   NOT NULL                COMMENT 'EDOP用户ID',
  `grant_token_hash` CHAR(64)     NOT NULL                COMMENT 'grant_token的SHA-256哈希',
  `phone_snapshot`   VARCHAR(20)  DEFAULT ''              COMMENT '授权时手机号快照(换绑检测)',
  `client_desc`      VARCHAR(100) DEFAULT ''              COMMENT '授权来源描述',
  `status`           CHAR(1)      NOT NULL DEFAULT '0'    COMMENT '状态（0正常 1停用）',
  `expire_time`      DATETIME     DEFAULT NULL            COMMENT '过期时间(90天滚动续期)',
  `last_used_time`   DATETIME     DEFAULT NULL            COMMENT '最近使用时间(僵尸授权依据)',
  `create_by`        VARCHAR(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`      DATETIME     DEFAULT NULL            COMMENT '创建时间',
  `update_by`        VARCHAR(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`      DATETIME     DEFAULT NULL            COMMENT '更新时间',
  `remark`           VARCHAR(255) DEFAULT NULL            COMMENT '备注',
  `del_flag`         CHAR(1)      DEFAULT '0'             COMMENT '删除标志（0存在 2删除）',
  PRIMARY KEY (`grant_id`),
  UNIQUE KEY `uk_token_hash` (`grant_token_hash`),
  KEY `idx_user_id` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=1 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='连接器逐用户授权表';

-- 9.2 授权管理菜单（幂等：C 按 perms 判重，F 动态取父菜单）
INSERT INTO sys_menu
  (menu_name, parent_id, order_num, path, component, query, route_name,
   is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '连接器授权', 1, 12, 'connectorGrant', 'system/connectorGrant/index', NULL, '',
       1, 0, 'C', '0', '0', 'edop:grant:list', 'guide', 'admin', NOW(),
       'EDOP连接器逐用户授权管理菜单'
FROM DUAL
WHERE NOT EXISTS (
    SELECT 1 FROM (SELECT menu_id FROM sys_menu WHERE perms = 'edop:grant:list') AS _m
);

INSERT INTO sys_menu
  (menu_name, parent_id, order_num, path, component, query, route_name,
   is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '授权查询', p.menu_id, 1, '#', '', NULL, '',
       1, 0, 'F', '0', '0', 'edop:grant:query', '#', 'admin', NOW()
FROM (SELECT menu_id FROM sys_menu WHERE perms = 'edop:grant:list' ORDER BY menu_id LIMIT 1) p
WHERE NOT EXISTS (
    SELECT 1 FROM (SELECT menu_id FROM sys_menu WHERE perms = 'edop:grant:query') AS _q
);

INSERT INTO sys_menu
  (menu_name, parent_id, order_num, path, component, query, route_name,
   is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '授权吊销', p.menu_id, 2, '#', '', NULL, '',
       1, 0, 'F', '0', '0', 'edop:grant:revoke', '#', 'admin', NOW()
FROM (SELECT menu_id FROM sys_menu WHERE perms = 'edop:grant:list' ORDER BY menu_id LIMIT 1) p
WHERE NOT EXISTS (
    SELECT 1 FROM (SELECT menu_id FROM sys_menu WHERE perms = 'edop:grant:revoke') AS _r
);

-- 已存在 F 按钮但 parent_id 挂错/失效时纠正
UPDATE sys_menu f
JOIN (SELECT menu_id FROM sys_menu WHERE perms = 'edop:grant:list' ORDER BY menu_id LIMIT 1) p
SET f.parent_id = p.menu_id
WHERE f.perms IN ('edop:grant:query', 'edop:grant:revoke')
  AND f.parent_id <> p.menu_id;

-- 9.3 MCP 只读服务角色 + 服务账号
INSERT INTO sys_role
  (role_name, role_key, role_sort, data_scope, menu_check_strictly, dept_check_strictly,
   status, del_flag, create_by, create_time, remark)
SELECT 'EDOP-MCP只读服务', 'edop_mcp_readonly', 99, '1', 1, 1, '0', '0', 'admin', NOW(),
       'WorkBuddy 连接器专用只读服务账号角色（勿人工登录）'
FROM DUAL
WHERE NOT EXISTS (
    SELECT 1 FROM (SELECT role_id FROM sys_role WHERE role_key = 'edop_mcp_readonly' AND del_flag = '0') AS _r
);

INSERT INTO sys_user
  (dept_id, user_name, nick_name, user_type, email, phonenumber, sex, avatar,
   password, status, del_flag, create_by, create_time, remark)
SELECT (SELECT dept_id FROM sys_dept WHERE status = '0' AND del_flag = '0'
        ORDER BY parent_id, order_num LIMIT 1),
       'edop-mcp', 'MCP服务账号', '00', '', '', '2', '',
       '$2a$10$bbMq9tKvDJT2Of744WRJgO/ipX7HZKgrSDzuQ0BbGXolRZQBxnBTO',
       '0', '0', 'admin', NOW(), 'WorkBuddy 连接器专用服务账号（勿人工登录）'
FROM DUAL
WHERE NOT EXISTS (
    SELECT 1 FROM (SELECT user_id FROM sys_user WHERE user_name = 'edop-mcp' AND del_flag = '0') AS _u
);

INSERT INTO sys_user_role (user_id, role_id)
SELECT u.user_id, r.role_id
FROM sys_user u
JOIN sys_role r ON r.role_key = 'edop_mcp_readonly' AND r.del_flag = '0'
WHERE u.user_name = 'edop-mcp' AND u.del_flag = '0'
  AND NOT EXISTS (
      SELECT 1 FROM sys_user_role ur WHERE ur.user_id = u.user_id AND ur.role_id = r.role_id
  );

-- 9.4 pjm:project:list 权限点（父菜单动态解析，无 pjm 模块的环境自动跳过）
SET @pjm_parent := (
    SELECT menu_id FROM (
        SELECT menu_id FROM sys_menu WHERE menu_id = 906203
        UNION ALL
        SELECT m.menu_id FROM sys_menu m JOIN sys_menu p ON m.parent_id = p.menu_id
        WHERE p.path = 'pjm' AND m.menu_type = 'C' ORDER BY menu_id LIMIT 1
    ) t LIMIT 1
);
INSERT INTO sys_menu
  (menu_name, parent_id, order_num, path, component, query, route_name,
   is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '项目列表查询', @pjm_parent, 1, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'pjm:project:list', '#', 'admin', NOW(),
       'MCP 只读服务账号权限'
FROM DUAL
WHERE @pjm_parent IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM (SELECT menu_id FROM sys_menu WHERE perms = 'pjm:project:list') AS _x
);

-- 9.5 服务账号角色授权：12 个权限点 + 完整父级菜单链
INSERT INTO sys_role_menu (role_id, menu_id)
WITH RECURSIVE target_menus AS (
    SELECT m.menu_id, m.parent_id
    FROM sys_menu m
    WHERE m.perms IN (
        'bi:dashboard:view', 'bi:metric:list',
        'wms:inventory:list', 'wms:statistics:list',
        'marketing:order:list', 'marketing:report:view',
        'pms:order:list', 'pms:dashboard:view',
        'pjm:project:list', 'safety:hazard:list',
        'qms:task:list', 'bid:project:list'
    )
    UNION
    SELECT p.menu_id, p.parent_id
    FROM sys_menu p
    JOIN target_menus t ON p.menu_id = t.parent_id
    WHERE p.parent_id <> 0 OR p.menu_id = 0
)
SELECT r.role_id, tm.menu_id
FROM sys_role r
CROSS JOIN (SELECT DISTINCT menu_id FROM target_menus) tm
WHERE r.role_key = 'edop_mcp_readonly' AND r.del_flag = '0'
  AND NOT EXISTS (
      SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = tm.menu_id
  );

-- 9.6 业务角色授权（逐用户模式所需权限点）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id
FROM sys_role r
JOIN sys_menu m ON m.perms = 'pjm:project:list'
WHERE r.role_key IN ('common_user', 'dept_leader', 'business_manager', 'general_manager')
  AND r.del_flag = '0' AND r.status = '0'
  AND NOT EXISTS (
      SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id
  );

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id
FROM sys_role r
JOIN sys_menu m ON m.perms = 'bid:project:list'
WHERE r.role_key IN ('pms_director', 'pms_manager', 'pms_buyer', 'pms_receiver', 'pms_supplier_mgr')
  AND r.del_flag = '0' AND r.status = '0'
  AND NOT EXISTS (
      SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id
  );

-- ============================================================
-- PART 10. 总自检（只读，PASS/FAIL 逐项输出）
-- ============================================================
SELECT '=== 2026-11-24 升级自检 ===' AS section;

SELECT '1.请假业务表flow_data_leave_form列数' AS check_item, COUNT(*) AS actual, '=19' AS expected,
       IF(COUNT(*)=19,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='flow_data_leave_form';

SELECT '2.OA台账表(印章/车辆/司机/保险)' AS check_item, COUNT(*) AS actual, '=4' AS expected,
       IF(COUNT(*)=4,'PASS','FAIL') AS result
FROM information_schema.tables WHERE TABLE_SCHEMA=DATABASE()
  AND table_name IN ('biz_oa_seal','biz_oa_vehicle','biz_oa_driver','biz_oa_vehicle_insurance');

SELECT '3.OA字典类型' AS check_item, COUNT(*) AS actual, '=7' AS expected,
       IF(COUNT(*)=7,'PASS','FAIL') AS result
FROM sys_dict_type WHERE dict_type IN ('oa_seal_type','oa_seal_status','oa_vehicle_type','oa_vehicle_status','oa_driver_status','oa_insurance_type','oa_insurance_status');

SELECT '4.OA菜单(9064000~9064406)' AS check_item, COUNT(*) AS actual, '=29' AS expected,
       IF(COUNT(*)=29,'PASS','FAIL') AS result
FROM sys_menu WHERE menu_id BETWEEN 9064000 AND 9064499;

SELECT '5.司机表driver_no已移除' AS check_item, COUNT(*) AS actual, '=0' AS expected,
       IF(COUNT(*)=0,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='biz_oa_driver' AND COLUMN_NAME='driver_no';

SELECT '6.保险表投保单号/类型/保额已移除' AS check_item, COUNT(*) AS actual, '=0' AS expected,
       IF(COUNT(*)=0,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='biz_oa_vehicle_insurance'
  AND COLUMN_NAME IN ('insurance_no','insurance_type','insured_amount');

SELECT '7.保险表policy_no可空' AS check_item, COUNT(*) AS actual, '=1' AS expected,
       IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='biz_oa_vehicle_insurance'
  AND COLUMN_NAME='policy_no' AND IS_NULLABLE='YES';

SELECT '8.车辆表owner_dept_id' AS check_item, COUNT(*) AS actual, '=1' AS expected,
       IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='biz_oa_vehicle' AND COLUMN_NAME='owner_dept_id';

SELECT '9.物料表cost_price' AS check_item, COUNT(*) AS actual, '=1' AS expected,
       IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_material' AND COLUMN_NAME='cost_price';

SELECT '10.库存金额权限点' AS check_item, COUNT(*) AS actual, '>=1' AS expected,
       IF(COUNT(*)>=1,'PASS','FAIL') AS result
FROM sys_menu WHERE perms='wms:inventory:amount';

SELECT '11.绑定表user_id列' AS check_item, COUNT(*) AS actual, '=1' AS expected,
       IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='integration_user_binding' AND COLUMN_NAME='user_id';

SELECT '12.绑定表uk_connector_user_id' AS check_item, COUNT(DISTINCT INDEX_NAME) AS actual, '=1' AS expected,
       IF(COUNT(DISTINCT INDEX_NAME)=1,'PASS','FAIL') AS result
FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='integration_user_binding' AND INDEX_NAME='uk_connector_user_id';

SELECT '13.绑定表旧索引uk_connector_employee已删' AS check_item, COUNT(DISTINCT INDEX_NAME) AS actual, '=0' AS expected,
       IF(COUNT(DISTINCT INDEX_NAME)=0,'PASS','FAIL') AS result
FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='integration_user_binding' AND INDEX_NAME='uk_connector_employee';

SELECT '14.绑定表一一绑定冲突(应0行)' AS check_item, COUNT(*) AS actual, '=0' AS expected,
       IF(COUNT(*)=0,'PASS','FAIL') AS result
FROM (
  SELECT connector_type, user_id FROM integration_user_binding WHERE user_id IS NOT NULL GROUP BY connector_type, user_id HAVING COUNT(*)>1
) d;

SELECT '15.AI意图总数' AS check_item, COUNT(*) AS actual, '>=116' AS expected,
       IF(COUNT(*)>=116,'PASS','FAIL') AS result
FROM ai_nav_intent;

SELECT '16.AI导航开关' AS check_item, COUNT(*) AS actual, '=1' AS expected,
       IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM sys_config WHERE config_key='ai.nav.enabled';

SELECT '17.AI导航权限点(6个含list)' AS check_item, COUNT(DISTINCT perms) AS actual, '=6' AS expected,
       IF(COUNT(DISTINCT perms)=6,'PASS','FAIL') AS result
FROM sys_menu WHERE perms IN ('ai:nav:list','ai:nav:query','ai:nav:add','ai:nav:edit','ai:nav:remove','ai:knowledge:nav');

SELECT '18.菜单直达配置菜单存在' AS check_item, COUNT(*) AS actual, '=1' AS expected,
       IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM sys_menu WHERE path='nav' AND parent_id=905788 AND menu_type='C';

SELECT '19.意图ai_9064621指向真实菜单' AS check_item, COUNT(*) AS actual, '=1' AS expected,
       IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM ai_nav_intent i JOIN sys_menu m ON m.menu_id = i.menu_id AND m.path='nav' AND m.parent_id=905788
WHERE i.intent_key='ai_9064621';

SELECT '20.知识文档nav_menu_id字段' AS check_item, COUNT(*) AS actual, '=1' AS expected,
       IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ai_knowledge_doc' AND COLUMN_NAME='nav_menu_id';

SELECT '21.问答历史nav_actions_json' AS check_item, COUNT(*) AS actual, '=2' AS expected,
       IF(COUNT(*)=2,'PASS','FAIL') AS result
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE()
  AND TABLE_NAME IN ('ai_qa_history','ai_nlq_history') AND COLUMN_NAME='nav_actions_json';

SELECT '22.连接器授权表' AS check_item, COUNT(*) AS actual, '=1' AS expected,
       IF(COUNT(*)=1,'PASS','FAIL') AS result
FROM information_schema.tables WHERE TABLE_SCHEMA=DATABASE() AND table_name='edop_connector_grant';

SELECT '23.连接器授权菜单' AS check_item, COUNT(DISTINCT perms) AS actual, '=3' AS expected,
       IF(COUNT(DISTINCT perms)=3,'PASS','FAIL') AS result
FROM sys_menu WHERE perms IN ('edop:grant:list','edop:grant:query','edop:grant:revoke');

SELECT '24.请假表单定义(依赖11-19包先行)' AS check_item, COUNT(*) AS actual, '>=1' AS expected,
       IF(COUNT(*)>=1,'PASS','FAIL') AS result
FROM flow_form WHERE form_key='leave_form';

SELECT '=== 升级自检完成 ===' AS section;

-- =====================================================================
-- [90.40] 商品/客户分类与物料辅助单位（跨分支通用，幂等）
-- 1) wms_material：aux_unit / aux_rate / sale_price 三列（缺失才加）
-- 2) 分类表：wms_goods_category（商品分类树）、mk_customer_category（客户分类树）
-- 3) 菜单：商品管理 907100、商品分类维护 907101、客户分类维护 907110、
--          客户商品价格 907120，以及对应按钮权限
-- 4) 授予 admin 角色（role_id = 1）
-- 说明：不含任何分支专属分类明细，分类数据由各分支自行维护
-- =====================================================================

-- ---------- 1) wms_material 辅助单位与售价 ----------
SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'aux_unit');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE wms_material ADD COLUMN aux_unit varchar(20) DEFAULT NULL COMMENT ''辅助计量单位（如：件/箱）''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'aux_rate');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE wms_material ADD COLUMN aux_rate decimal(18,4) DEFAULT NULL COMMENT ''辅助单位换算率（1辅助单位=aux_rate×基本单位）''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'sale_price');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE wms_material ADD COLUMN sale_price decimal(18,2) DEFAULT NULL COMMENT ''商品默认售价''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 2) 分类表（不存在才创建，排序规则随后由 [90.30] 统一） ----------
CREATE TABLE IF NOT EXISTS wms_goods_category (
  category_id   bigint       NOT NULL AUTO_INCREMENT COMMENT '商品分类ID',
  parent_id     bigint       DEFAULT '0' COMMENT '父分类ID（0=根）',
  category_name varchar(100) NOT NULL COMMENT '分类名称',
  order_num     int          DEFAULT '0' COMMENT '显示顺序',
  status        char(1)      DEFAULT '0' COMMENT '状态（0正常 1停用）',
  del_flag      char(1)      DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  create_by     varchar(64)  DEFAULT '' COMMENT '创建者',
  create_time   datetime     DEFAULT NULL COMMENT '创建时间',
  update_by     varchar(64)  DEFAULT '' COMMENT '更新者',
  update_time   datetime     DEFAULT NULL COMMENT '更新时间',
  remark        varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (category_id),
  KEY idx_goods_cat_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='商品分类树（销售视角，成品分类）';

CREATE TABLE IF NOT EXISTS mk_customer_category (
  category_id   bigint       NOT NULL AUTO_INCREMENT COMMENT '客户分类ID',
  parent_id     bigint       DEFAULT '0' COMMENT '父分类ID（0=根）',
  category_name varchar(100) NOT NULL COMMENT '分类名称（如：曲靖市场/超市市场）',
  order_num     int          DEFAULT '0' COMMENT '显示顺序',
  status        char(1)      DEFAULT '0' COMMENT '状态（0正常 1停用）',
  del_flag      char(1)      DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  create_by     varchar(64)  DEFAULT '' COMMENT '创建者',
  create_time   datetime     DEFAULT NULL COMMENT '创建时间',
  update_by     varchar(64)  DEFAULT '' COMMENT '更新者',
  update_time   datetime     DEFAULT NULL COMMENT '更新时间',
  remark        varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (category_id),
  KEY idx_cust_cat_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户分类树（区域市场分类）';

-- ---------- 3) 菜单与按钮权限（父级不存在则跳过） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907100, '商品管理', 2001, 4, 'goodsView', 'wms/goodsView/index', '', 'WmsGoodsView', 1, 0, 'C', '0', '0', 'wms:material:list', 'shopping', 'admin', sysdate(), '商品管理查询视图（左商品分类树+右明细，数据源=物料成品）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907100)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2001);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907101, '商品分类维护', 2001, 5, 'goodsCategory', 'wms/goodsCategory/index', '', 'WmsGoodsCategory', 1, 0, 'C', '0', '0', 'wms:goodsCategory:list', 'tree-table', 'admin', sysdate(), '商品分类树前台维护（引用保护）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907101)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2001);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907102, '分类查询', 907101, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:query', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907102);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907103, '分类新增', 907101, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:add', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907103);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907104, '分类修改', 907101, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907104);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907105, '分类删除', 907101, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:remove', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907105);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907110, '客户分类维护', 4000, 40, 'customerCategory', 'mk/customerCategory/index', '', 'MkCustomerCategory', 1, 0, 'C', '0', '0', 'mk:customerCategory:list', 'tree', 'admin', sysdate(), '客户分类树前台维护（区域市场分类，引用保护）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907110)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4000);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907111, '分类查询', 907110, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:query', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907111);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907112, '分类新增', 907110, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:add', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907112);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907113, '分类修改', 907110, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907113);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907114, '分类删除', 907110, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:remove', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907114);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907120, '客户商品价格', 4000, 41, 'customerPrice', 'mk/customerPrice/index', '', 'MkCustomerPrice', 1, 0, 'C', '0', '0', 'mk:customerPrice:list', 'money', 'admin', sysdate(), '客户×商品默认价维护（方案B自动回写）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907120)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4000);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907121, '价格修改', 907120, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907121);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907122, '价格删除', 907120, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:remove', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907122);

-- ---------- 4) admin 角色授权 ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (907100,907101,907102,907103,907104,907105,907110,907111,907112,907113,907114,907120,907121,907122)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);

SELECT 'GOODS_CATEGORY_PATCH_APPLIED' AS patch_result;
-- =====================================================================
-- [90.30] 排序规则自适应归一化（幂等，不删数据、不动未列出的表）
-- 目的：把本次升级涉及的业务表统一到本库既有业务表的主流排序规则，
--       避免 utf8mb4_0900_ai_ci 与 utf8mb4_general_ci 混用，
--       导致 UNION / 字符串比较报 Illegal mix of collations (1271)。
-- 目标规则：mk_order -> mk_customer -> 本库默认，逐级回退。
-- 说明：不改库默认排序规则（该语句不支持预处理协议），
--       后续脚本新建的表由本段在每次升级时自动归正。
-- =====================================================================
SET @target_coll := (SELECT TABLE_COLLATION FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order');
SET @target_coll := IFNULL(@target_coll, (SELECT TABLE_COLLATION FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer'));
SET @target_coll := IFNULL(@target_coll, (SELECT DEFAULT_COLLATION_NAME FROM information_schema.SCHEMATA WHERE SCHEMA_NAME = DATABASE()));
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_exchange CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_exchange_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange_approve_log' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_exchange_approve_log CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_return' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_return CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_return_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_return_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_bill_reverse' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_bill_reverse CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_purchase_billing' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_purchase_billing CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_purchase_billing_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_purchase_billing_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer_category' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_customer_category CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer_price' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_customer_price CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer_price_log' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_customer_price_log CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer_change_log' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_customer_change_log CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_dealer_profile' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_dealer_profile CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_dealer_sell_flow' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_dealer_sell_flow CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_supplier_ap' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_supplier_ap CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_supplier_payment' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_supplier_payment CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_supplier_payment_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_supplier_payment_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_policy' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_price_policy CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_rebate_policy' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_rebate_policy CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_rebate_settle' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_rebate_settle CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_rebate_offset' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_rebate_offset CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_role_auth' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_price_role_auth CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_bid_archive' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_bid_archive CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_bid_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_bid_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pms_payment_plan' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE pms_payment_plan CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pms_payment_record' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE pms_payment_record CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_goods_category' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE wms_goods_category CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SELECT CONCAT('COLLATION_NORMALIZED target=', @target_coll) AS collation_result;



-- =====================================================================
-- [90.50] 营销管理菜单结构对齐（跨分支通用，幂等）
-- 目标：与 DWX 现行结构一致
--   1) 解散 4005 合同订单：4090 -> 销售合同管理(挂 4000 第5位)
--      4100 -> 销售开单(挂 4487 第1位)，4005 隐藏
--   2) 4000 / 4001 / 4487 子菜单排序、可见性对齐
--   3) 流水菜单按 path 归并（不新增重复菜单）
--   4) 缺失菜单补插：4070 商机看板、4205 流向登记、
--      907132 销售换货、907151 返利结算、9064626 审批开关
-- 说明：各分支专属菜单（如 YDDF 项目管理/团队管理、4006 数据分析）保留不动，
--       仅把 4006 序号沉到 95，避免与 DWX 排序冲突。
-- =====================================================================

-- ---------- 1) 4000 直属目录 ----------
UPDATE sys_menu SET menu_name = '客户管理', parent_id = 4000, order_num = 1, visible = '0' WHERE menu_id = 4001;
UPDATE sys_menu SET menu_name = '线索管理', parent_id = 4000, order_num = 2 WHERE menu_id = 4002;
UPDATE sys_menu SET menu_name = '营销活动', parent_id = 4000, order_num = 3 WHERE menu_id = 4004;
UPDATE sys_menu SET menu_name = '商机管理', parent_id = 4000, order_num = 4 WHERE menu_id = 4003;
UPDATE sys_menu SET menu_name = '销售合同管理', parent_id = 4000, order_num = 5, path = 'contract',
       component = 'mk/contract/index', perms = 'marketing:contract:list' WHERE menu_id = 4090;
UPDATE sys_menu SET menu_name = '销售订单执行', parent_id = 4000, order_num = 6 WHERE menu_id = 4487;
UPDATE sys_menu SET parent_id = 4000, order_num = 7, visible = '1' WHERE menu_id = 4552;
UPDATE sys_menu SET parent_id = 4000, order_num = 8 WHERE menu_id = 9062210;
UPDATE sys_menu SET menu_name = '投标管理', parent_id = 4000, order_num = 11, visible = '1' WHERE menu_id = 905886;
UPDATE sys_menu SET parent_id = 4000, order_num = 99 WHERE menu_id = 4140;
UPDATE sys_menu SET order_num = 95 WHERE menu_id = 4006;
UPDATE sys_menu SET visible = '1' WHERE menu_id = 4005;

-- ---------- 2) 4487 销售订单执行 子菜单 ----------
UPDATE sys_menu SET menu_name = '销售开单', parent_id = 4487, order_num = 1, path = 'order',
       component = 'mk/order/index', perms = 'marketing:order:list' WHERE menu_id = 4100;
UPDATE sys_menu SET menu_name = '销售退货', parent_id = 4487, order_num = 3 WHERE menu_id = 4158;
UPDATE sys_menu SET parent_id = 4487, order_num = 4 WHERE menu_id = 4488;
UPDATE sys_menu SET menu_name = '收款管理', parent_id = 4487, order_num = 5 WHERE menu_id = 4110;
UPDATE sys_menu SET parent_id = 4487, order_num = 6 WHERE menu_id = 4157;
UPDATE sys_menu SET parent_id = 4487, order_num = 10 WHERE menu_id = 4205;

-- ---------- 3) 4001 客户管理 下分类菜单归位 ----------
UPDATE sys_menu SET parent_id = 4001, order_num = 7 WHERE menu_id = 907110;
UPDATE sys_menu SET parent_id = 4001, order_num = 8, visible = '1' WHERE menu_id = 907120;

-- ---------- 4) 返利政策改名 + 返利结算归位 ----------
UPDATE sys_menu SET menu_name = '返利政策', path = 'policy',
       component = 'mk/rebate/policy/index', perms = 'marketing:rebate:list' WHERE menu_id = 9062221;

-- ---------- 5) 补插缺失菜单（存在即跳过） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 4070, '商机看板', 4003, 2, 'kanban', 'mk/opportunity/kanban', '', 'MkOpportunityKanban', 1, 0, 'C', '0', '0', 'marketing:opportunity:list', 'dashboard', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4070);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 4205, '流向登记', 4487, 10, 'dealerFlow', 'mk/dealerFlow/index', '', 'MkDealerFlow', 1, 0, 'C', '0', '0', 'marketing:flow:list', 'log', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4205);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907132, '销售换货', 4487, 2, 'saleExchangeBilling', 'mk/saleExchangeBilling/index', '', 'MkSaleExchangeBilling', 1, 0, 'C', '0', '0', 'mk:order:add', 'swap', 'admin', sysdate(), '销售换货一步式（换出出库+换入入库）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907132);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907151, '返利结算', 9062210, 3, 'settle', 'mk/rebate/settle/index', '', '', 1, 0, 'C', '0', '0', 'marketing:rebate:list', 'money', 'admin', sysdate(), '由返利管理页签拆分'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907151);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064626, '审批开关', 4000, 90, 'approvalSwitch', 'mk/approvalSwitch/index', '', 'MkApprovalSwitch', 1, 0, 'C', '0', '0', 'marketing:switch:list', 'switch', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064626);

-- ---------- 6) 流水菜单按 path 归并（各分支 ID 不同，统一口径） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907310, '收款流水统计', 4000, 9, 'customerAr', 'mk/customerAr/index', '', 'MkCustomerAr', 1, 0, 'C', '0', '0', 'marketing:customerAr:list', 'money', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path = 'customerAr' AND parent_id = 4000 AND menu_type = 'C');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907160, '营销经营流水', 4000, 10, 'billFlow', 'mk/billFlow/index', '', 'MkBillFlow', 1, 0, 'C', '0', '0', 'marketing:billFlow:list', 'chart', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path = 'billFlow' AND parent_id = 4000 AND menu_type = 'C');

UPDATE sys_menu SET menu_name = '收款流水统计', parent_id = 4000, order_num = 9, visible = '0',
       component = 'mk/customerAr/index', route_name = 'MkCustomerAr'
WHERE path = 'customerAr' AND menu_type = 'C';

UPDATE sys_menu SET menu_name = '营销经营流水', parent_id = 4000, order_num = 10, visible = '0',
       component = 'mk/billFlow/index', route_name = 'MkBillFlow'
WHERE path = 'billFlow' AND menu_type = 'C';

-- ---------- 7) 新插菜单授权（授给拥有其父菜单的角色） ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.menu_id
FROM sys_role_menu r
JOIN sys_menu m ON m.menu_id IN (4070, 4205, 907132, 907151, 9064626)
WHERE r.menu_id = m.parent_id
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.menu_id);


-- ---------- 8) 同 path 菜单去重（保留最小 ID，其余隐藏） ----------
UPDATE sys_menu s
JOIN (SELECT path, MIN(menu_id) AS keep_id FROM sys_menu
      WHERE menu_type = 'C' AND path IN ('customerAr','billFlow')
      GROUP BY path) d ON s.path = d.path
SET s.visible = IF(s.menu_id = d.keep_id, '0', '1')
WHERE s.menu_type = 'C';


-- ---------- 9) 审批开关补插（9064626 被其它菜单占用时改用 907210） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907210, '审批开关', 4000, 90, 'approvalSwitch', 'mk/approvalSwitch/index', '', 'MkApprovalSwitch', 1, 0, 'C', '0', '0', 'marketing:switch:list', 'switch', 'admin', sysdate(), ''
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name = '审批开关' AND parent_id = 4000)
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907210);

-- ---------- 10) 同名同父去重（保留最小 ID，其余隐藏） ----------
UPDATE sys_menu s
JOIN (SELECT menu_name, parent_id, MIN(menu_id) AS keep_id FROM sys_menu
      WHERE menu_name IN ('商机看板','销售换货','返利结算','审批开关','流向登记')
      GROUP BY menu_name, parent_id) d
  ON s.menu_name = d.menu_name AND s.parent_id = d.parent_id
SET s.visible = IF(s.menu_id = d.keep_id, '0', '1');

-- ---------- 11) 审批开关授权 ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, 907210 FROM sys_role_menu r
WHERE r.menu_id = 4000
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907210)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907210);

SELECT 'MK_MENU_ALIGN_APPLIED' AS align_result;

-- =====================================================================
-- [90.60] 采购管理菜单结构对齐（跨分支通用，幂等）
-- 目标：与 DWX 现行结构一致
--   1) 解散 4427 合同和订单管理：4428 -> 采购合同管理(挂 4197 第4位)
--      4434 -> 进货开单(挂 4441 第1位)，4427 隐藏
--   2) 4441 采购订单执行 子菜单排序对齐
--   3) 补插缺失菜单：907140 付款流水统计、907161 采购业务流水、
--      907301 付款管理、审批开关(907211，避免与各分支 9064629 冲突)
-- 说明：各分支专属菜单（耗用登记/采购统计分析/采购换货等）保留不动。
-- =====================================================================

-- ---------- 1) 解散合同和订单管理 ----------
UPDATE sys_menu SET visible = '1' WHERE menu_id = 4427;
UPDATE sys_menu SET menu_name = '采购合同管理', parent_id = 4197, order_num = 4, path = 'contract',
       component = 'pms/contract/index', perms = 'pms:contract:list', icon = 'clipboard' WHERE menu_id = 4428;
UPDATE sys_menu SET menu_name = '进货开单', parent_id = 4441, order_num = 1, path = 'order',
       component = 'pms/order/index', perms = 'pms:order:list', icon = 'shopping' WHERE menu_id = 4434;

-- ---------- 2) 采购订单执行 子菜单排序 ----------
UPDATE sys_menu SET parent_id = 4441, order_num = 2 WHERE menu_id = 4442;
UPDATE sys_menu SET menu_name = '采购退货', parent_id = 4441, order_num = 3 WHERE menu_id = 4448;
UPDATE sys_menu SET parent_id = 4441, order_num = 4 WHERE menu_id = 4454;

-- ---------- 3) 其他字段对齐 ----------
UPDATE sys_menu SET menu_name = '采购计划', component = 'pms/plan/index', perms = 'pms:plan:list' WHERE menu_id = 4418;
UPDATE sys_menu SET visible = '1' WHERE menu_id = 4460;
UPDATE sys_menu SET parent_id = 4197, order_num = 9 WHERE menu_id = 4462;

-- ---------- 4) 补插缺失菜单 ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907140, '付款流水统计', 4197, 7, 'supplierAp', 'mk/supplierAp/index', '', 'MkSupplierAp', 1, 0, 'C', '0', '0', 'mk:supplierAp:list', 'money', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907140);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907161, '采购业务流水', 4197, 8, 'billFlow', 'pms/billFlow/index', '', 'PmsBillFlow', 1, 0, 'C', '0', '0', 'pms:billFlow:list', 'chart', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907161);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907301, '付款管理', 4441, 5, 'payment', 'pms/payment/index', '', '', 1, 0, 'C', '0', '0', 'pms:payment:list', 'money', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907301);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907211, '审批开关', 4197, 90, 'approvalSwitch', 'pms/approvalSwitch/index', '', 'PmsApprovalSwitch', 1, 0, 'C', '0', '0', 'pms:switch:list', 'switch', 'admin', sysdate(), ''
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907211)
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name = '审批开关' AND parent_id = 4197);

-- ---------- 5) 授权（授给拥有其父菜单的角色） ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.menu_id
FROM sys_role_menu r
JOIN sys_menu m ON m.menu_id IN (907140, 907161, 907301, 907211)
WHERE r.menu_id = m.parent_id
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.menu_id);

SELECT 'PMS_MENU_ALIGN_APPLIED' AS align_result;

-- =====================================================================
-- [90.70] 菜单显示问题统一修复（跨分支通用，幂等）
-- 1) 路由名去重：同一 path 的 C 类菜单，除 menu_id 最小的一条外，
--    自动补 route_name = CONCAT('M', menu_id)，消除 vue-router 同名覆盖导致的 404
-- 2) 隐藏无任何子级的空目录（点击后空白页）
-- =====================================================================

-- ---------- 1) 路由名去重 ----------
UPDATE sys_menu s
JOIN (SELECT path, MIN(menu_id) AS keep_id FROM sys_menu
      WHERE menu_type = 'C' AND path IS NOT NULL AND path <> ''
      GROUP BY path) d ON s.path = d.path
SET s.route_name = CONCAT('M', s.menu_id)
WHERE s.menu_type = 'C'
  AND s.menu_id <> d.keep_id
  AND (s.route_name IS NULL OR s.route_name = '');

-- ---------- 2) 隐藏空目录 ----------
UPDATE sys_menu p
SET p.visible = '1'
WHERE p.menu_type = 'M'
  AND p.visible = '0'
  AND NOT EXISTS (SELECT 1 FROM (SELECT * FROM sys_menu) c
                  WHERE c.parent_id = p.menu_id AND c.menu_type IN ('M', 'C'));

SELECT 'MENU_DISPLAY_FIX_APPLIED' AS fix_result;

-- =====================================================================
-- [90.80] 编号规则模块归属修正（跨分支通用，幂等）
-- 问题：hr_/pms_/wms_ 开头的规则被错误登记为 mk 模块，
--       导致「营销管理 → 编号规则」页面混入其它模块规则。
-- 依据：DWX 中所有 hr_/pms_/wms_ 前缀规则的 module 均与前缀一致。
-- =====================================================================
UPDATE mk_number_rule SET module = 'hr'  WHERE LEFT(rule_code, 3) = 'hr_'  AND module <> 'hr';
UPDATE mk_number_rule SET module = 'pms' WHERE LEFT(rule_code, 4) = 'pms_' AND module <> 'pms';
UPDATE mk_number_rule SET module = 'wms' WHERE LEFT(rule_code, 4) = 'wms_' AND module <> 'wms';

-- 名称与 DWX 对齐
UPDATE mk_number_rule SET rule_name = '发货单号规则' WHERE rule_code = 'shipment' AND rule_name = '发货编号';

-- 自检：仍存在前缀与模块不一致的行（应为空）
SELECT CONCAT('NUMBER_RULE_MODULE_MISMATCH=', COUNT(*)) AS check_result
FROM mk_number_rule
WHERE (LEFT(rule_code, 3) = 'hr_' AND module <> 'hr')
   OR (LEFT(rule_code, 4) = 'pms_' AND module <> 'pms')
   OR (LEFT(rule_code, 4) = 'wms_' AND module <> 'wms');

SELECT 'NUMBER_RULE_FIX_APPLIED' AS fix_result;
