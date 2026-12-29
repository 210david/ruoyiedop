-- =====================================================================
-- APS 计划排程模块 一体化脚本（aps_all.sql）
-- 独立模块 ruoyi-aps，不改动生产管控（mms）现有代码；
-- 与生产管控衔接经开放接口（OpenApsController）进度回传。
-- 四段式：一、业务表 DDL；二、字典；三、菜单权限（21000 段）；四、编号规则
-- 依据：合同清单“计划排程”模块；实施方案第12/17页组件
-- （生产计划编制、工单下发、生产进度看板、订单生产跟踪）
-- =====================================================================

-- =====================================================================
-- 一、业务表 DDL
-- =====================================================================

-- 1. 待排产需求表（销售订单自动同步 + 手工新增，转计划后关闭）
DROP TABLE IF EXISTS `aps_demand`;
CREATE TABLE `aps_demand` (
  `demand_id`     BIGINT(20)   NOT NULL AUTO_INCREMENT COMMENT '需求ID',
  `demand_no`     VARCHAR(64)  NOT NULL                COMMENT '需求单号（aps_demand 规则自动生成）',
  `order_id`      BIGINT(20)   DEFAULT NULL            COMMENT '销售订单ID（mk_order）',
  `order_no`      VARCHAR(64)  DEFAULT ''              COMMENT '销售订单号',
  `order_item_id` BIGINT(20)   DEFAULT NULL            COMMENT '订单明细ID（mk_order_item）',
  `line_no`       INT(4)       DEFAULT NULL            COMMENT '订单行号',
  `customer_name` VARCHAR(128) DEFAULT ''              COMMENT '客户名称（冗余）',
  `product_id`    BIGINT(20)   DEFAULT NULL            COMMENT '产品ID',
  `product_code`  VARCHAR(64)  DEFAULT ''              COMMENT '产品编码（mk_order_item.material_code）',
  `product_name`  VARCHAR(128) DEFAULT ''              COMMENT '产品名称',
  `spec_model`    VARCHAR(128) DEFAULT ''              COMMENT '规格型号',
  `unit`          VARCHAR(32)  DEFAULT ''              COMMENT '计量单位',
  `demand_qty`    DECIMAL(18,2) DEFAULT 0             COMMENT '订单数量',
  `planed_qty`    DECIMAL(18,2) DEFAULT 0             COMMENT '已转计划数量',
  `demand_date`   DATE         DEFAULT NULL            COMMENT '交货日期',
  `is_export`     CHAR(1)      DEFAULT '0'             COMMENT '是否出口订单（0=否,1=是）',
  `demand_status` VARCHAR(10)  DEFAULT '0'             COMMENT '需求状态（字典 aps_demand_status：0=待排产,1=已转计划,2=已关闭）',
  `dept_id`       BIGINT(20)   DEFAULT NULL            COMMENT '部门ID（数据权限）',
  `del_flag`      CHAR(1)      DEFAULT '0'             COMMENT '删除标志（0=存在,2=删除）',
  `create_by`     VARCHAR(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`   DATETIME                             COMMENT '创建时间',
  `update_by`     VARCHAR(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`   DATETIME                             COMMENT '更新时间',
  `remark`        VARCHAR(500) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`demand_id`),
  UNIQUE KEY `uk_aps_demand_no` (`demand_no`),
  KEY `idx_demand_order` (`order_id`, `order_item_id`),
  KEY `idx_demand_status` (`demand_status`),
  KEY `idx_demand_product` (`product_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='待排产需求表';

-- 2. 生产计划表（计划编制/调整/下发主表）
DROP TABLE IF EXISTS `aps_plan`;
CREATE TABLE `aps_plan` (
  `plan_id`       BIGINT(20)    NOT NULL AUTO_INCREMENT COMMENT '计划ID',
  `plan_no`       VARCHAR(64)   NOT NULL                COMMENT '计划编号（aps_plan 规则自动生成）',
  `plan_name`     VARCHAR(128)  DEFAULT ''              COMMENT '计划名称',
  `demand_id`     BIGINT(20)    DEFAULT NULL            COMMENT '来源需求ID（aps_demand，手工计划为空）',
  `order_id`      BIGINT(20)    DEFAULT NULL            COMMENT '销售订单ID（冗余）',
  `order_no`      VARCHAR(64)   DEFAULT ''              COMMENT '销售订单号（冗余）',
  `customer_name` VARCHAR(128)  DEFAULT ''              COMMENT '客户名称（冗余）',
  `is_export`     CHAR(1)       DEFAULT '0'             COMMENT '是否出口订单（0=否,1=是）',
  `product_id`    BIGINT(20)    DEFAULT NULL            COMMENT '产品ID',
  `product_code`  VARCHAR(64)   DEFAULT ''              COMMENT '产品编码',
  `product_name`  VARCHAR(128)  DEFAULT ''              COMMENT '产品名称',
  `spec_model`    VARCHAR(128)  DEFAULT ''              COMMENT '规格型号',
  `unit`          VARCHAR(32)   DEFAULT ''              COMMENT '计量单位',
  `plan_qty`      DECIMAL(18,2) DEFAULT 0               COMMENT '计划数量',
  `plan_start`    DATE          DEFAULT NULL            COMMENT '计划开始日期',
  `plan_finish`   DATE          DEFAULT NULL            COMMENT '计划完工日期',
  `priority`      VARCHAR(10)   DEFAULT '0'             COMMENT '优先级（字典 aps_priority：0=普通,1=加急,2=特急）',
  `plan_status`   VARCHAR(10)   DEFAULT '0'             COMMENT '计划状态（字典 aps_plan_status：0=编制中,1=已下发,2=执行中,3=已完成,4=已取消）',
  `issue_by`      VARCHAR(64)   DEFAULT ''              COMMENT '下发人',
  `issue_time`    DATETIME      DEFAULT NULL            COMMENT '下发时间',
  `dept_id`       BIGINT(20)    DEFAULT NULL            COMMENT '部门ID（数据权限）',
  `del_flag`      CHAR(1)       DEFAULT '0'             COMMENT '删除标志（0=存在,2=删除）',
  `create_by`     VARCHAR(64)   DEFAULT ''              COMMENT '创建者',
  `create_time`   DATETIME                              COMMENT '创建时间',
  `update_by`     VARCHAR(64)   DEFAULT ''              COMMENT '更新者',
  `update_time`   DATETIME                              COMMENT '更新时间',
  `remark`        VARCHAR(500)  DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`plan_id`),
  UNIQUE KEY `uk_aps_plan_no` (`plan_no`),
  KEY `idx_plan_order` (`order_id`),
  KEY `idx_plan_status` (`plan_status`),
  KEY `idx_plan_product` (`product_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='生产计划表';

-- 3. 生产工单表（APS 自有工单：下发执行，进度经开放接口回传）
DROP TABLE IF EXISTS `aps_work_order`;
CREATE TABLE `aps_work_order` (
  `wo_id`         BIGINT(20)    NOT NULL AUTO_INCREMENT COMMENT '工单ID',
  `wo_no`         VARCHAR(64)   NOT NULL                COMMENT '工单号（aps_wo 规则自动生成）',
  `plan_id`       BIGINT(20)    DEFAULT NULL            COMMENT '来源计划ID（aps_plan）',
  `plan_no`       VARCHAR(64)   DEFAULT ''              COMMENT '来源计划编号（冗余）',
  `order_id`      BIGINT(20)    DEFAULT NULL            COMMENT '销售订单ID（冗余）',
  `order_no`      VARCHAR(64)   DEFAULT ''              COMMENT '销售订单号（冗余）',
  `product_id`    BIGINT(20)    DEFAULT NULL            COMMENT '产品ID',
  `product_code`  VARCHAR(64)   DEFAULT ''              COMMENT '产品编码',
  `product_name`  VARCHAR(128)  DEFAULT ''              COMMENT '产品名称',
  `spec_model`    VARCHAR(128)  DEFAULT ''              COMMENT '规格型号',
  `unit`          VARCHAR(32)   DEFAULT ''              COMMENT '计量单位',
  `plan_qty`      DECIMAL(18,2) DEFAULT 0               COMMENT '工单数量',
  `finish_qty`    DECIMAL(18,2) DEFAULT 0               COMMENT '已完成数量（进度回传累计）',
  `defect_qty`    DECIMAL(18,2) DEFAULT 0               COMMENT '不合格数量（进度回传累计）',
  `plan_start`    DATE          DEFAULT NULL            COMMENT '计划开始日期',
  `plan_finish`   DATE          DEFAULT NULL            COMMENT '计划完工日期',
  `actual_start`  DATETIME      DEFAULT NULL            COMMENT '实际开工时间（首次进度回传写入）',
  `actual_finish` DATETIME      DEFAULT NULL            COMMENT '实际完工时间（完成时写入）',
  `priority`      VARCHAR(10)   DEFAULT '0'             COMMENT '优先级（字典 aps_priority）',
  `craft_id`      BIGINT(20)    DEFAULT NULL            COMMENT '工艺档案ID（pdm_craft，下发时按产品编码自动引用生效工艺）',
  `craft_no`      VARCHAR(64)   DEFAULT ''              COMMENT '工艺编号（冗余）',
  `craft_version` VARCHAR(32)   DEFAULT ''              COMMENT '工艺生效版本号（下发时快照）',
  `wo_status`     VARCHAR(10)   DEFAULT '0'             COMMENT '工单状态（字典 aps_wo_status：0=已下发,1=执行中,2=已完成,3=已关闭,4=已作废）',
  `issue_by`      VARCHAR(64)   DEFAULT ''              COMMENT '下发人',
  `issue_time`    DATETIME      DEFAULT NULL            COMMENT '下发时间',
  `close_reason`  VARCHAR(500)  DEFAULT ''              COMMENT '关闭/作废原因',
  `dept_id`       BIGINT(20)    DEFAULT NULL            COMMENT '部门ID（数据权限）',
  `del_flag`      CHAR(1)       DEFAULT '0'             COMMENT '删除标志（0=存在,2=删除）',
  `create_by`     VARCHAR(64)   DEFAULT ''              COMMENT '创建者',
  `create_time`   DATETIME                              COMMENT '创建时间',
  `update_by`     VARCHAR(64)   DEFAULT ''              COMMENT '更新者',
  `update_time`   DATETIME                              COMMENT '更新时间',
  `remark`        VARCHAR(500)  DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`wo_id`),
  UNIQUE KEY `uk_aps_wo_no` (`wo_no`),
  KEY `idx_wo_plan` (`plan_id`),
  KEY `idx_wo_order` (`order_id`),
  KEY `idx_wo_status` (`wo_status`),
  KEY `idx_wo_product` (`product_code`),
  KEY `idx_wo_craft` (`craft_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='生产工单表（APS）';

-- 4. 工单进度回传表（生产执行侧经开放接口上报，驱动进度看板）
DROP TABLE IF EXISTS `aps_wo_progress`;
CREATE TABLE `aps_wo_progress` (
  `progress_id`  BIGINT(20)    NOT NULL AUTO_INCREMENT COMMENT '进度ID',
  `wo_id`        BIGINT(20)    NOT NULL                COMMENT '工单ID',
  `wo_no`        VARCHAR(64)   DEFAULT ''              COMMENT '工单号（冗余）',
  `process_name` VARCHAR(128)  DEFAULT ''              COMMENT '工序名称',
  `report_qty`   DECIMAL(18,2) DEFAULT 0               COMMENT '本次报工合格数量',
  `defect_qty`   DECIMAL(18,2) DEFAULT 0               COMMENT '本次不合格数量',
  `report_by`    VARCHAR(64)   DEFAULT ''              COMMENT '报工人',
  `report_time`  DATETIME      DEFAULT NULL            COMMENT '报工时间',
  `source`       VARCHAR(32)   DEFAULT 'openapi'       COMMENT '数据来源（openapi=开放接口,manual=手工）',
  `create_by`    VARCHAR(64)   DEFAULT ''              COMMENT '创建者',
  `create_time`  DATETIME                              COMMENT '创建时间',
  `remark`       VARCHAR(500)  DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`progress_id`),
  KEY `idx_progress_wo` (`wo_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工单进度回传表';

-- 5. 计划变更记录表（变更自动通知留痕；生产/仓储/采购岗位按消息中心待办推送）
DROP TABLE IF EXISTS `aps_change_log`;
CREATE TABLE `aps_change_log` (
  `change_id`     BIGINT(20)   NOT NULL AUTO_INCREMENT COMMENT '变更ID',
  `biz_type`      VARCHAR(10)  NOT NULL                COMMENT '业务类型（字典 aps_change_biz：1=生产计划,2=生产工单）',
  `biz_id`        BIGINT(20)   NOT NULL                COMMENT '业务ID',
  `biz_no`        VARCHAR(64)  DEFAULT ''              COMMENT '业务编号（计划号/工单号）',
  `change_type`   VARCHAR(10)  DEFAULT '1'             COMMENT '变更类型（字典 aps_change_type：1=内容调整,2=改期,3=改量,4=取消）',
  `change_before` VARCHAR(1000) DEFAULT ''             COMMENT '变更前内容',
  `change_after`  VARCHAR(1000) DEFAULT ''             COMMENT '变更后内容',
  `change_reason` VARCHAR(500) DEFAULT ''              COMMENT '变更原因',
  `create_by`     VARCHAR(64)  DEFAULT ''              COMMENT '变更人',
  `create_time`   DATETIME                             COMMENT '变更时间',
  `remark`        VARCHAR(500) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`change_id`),
  KEY `idx_change_biz` (`biz_type`, `biz_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='计划变更记录表';

-- =====================================================================
-- 二、字典
-- =====================================================================

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '计划状态', 'aps_plan_status', '0', 'admin', sysdate(), '计划排程模块：生产计划状态'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'aps_plan_status');

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '工单状态APS', 'aps_wo_status', '0', 'admin', sysdate(), '计划排程模块：生产工单状态'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'aps_wo_status');

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '需求状态', 'aps_demand_status', '0', 'admin', sysdate(), '计划排程模块：待排产需求状态'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'aps_demand_status');

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '优先级APS', 'aps_priority', '0', 'admin', sysdate(), '计划排程模块：优先级'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'aps_priority');

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '变更类型APS', 'aps_change_type', '0', 'admin', sysdate(), '计划排程模块：变更类型'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'aps_change_type');

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '变更业务类型APS', 'aps_change_biz', '0', 'admin', sysdate(), '计划排程模块：变更业务类型'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'aps_change_biz');

-- 计划状态
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '编制中', '0', 'aps_plan_status', '', 'info', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_plan_status' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '已下发', '1', 'aps_plan_status', '', 'primary', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_plan_status' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '执行中', '2', 'aps_plan_status', '', 'warning', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_plan_status' AND dict_value='2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '已完成', '3', 'aps_plan_status', '', 'success', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_plan_status' AND dict_value='3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 5, '已取消', '4', 'aps_plan_status', '', 'danger', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_plan_status' AND dict_value='4');

-- 工单状态
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '已下发', '0', 'aps_wo_status', '', 'primary', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_wo_status' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '执行中', '1', 'aps_wo_status', '', 'warning', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_wo_status' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '已完成', '2', 'aps_wo_status', '', 'success', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_wo_status' AND dict_value='2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '已关闭', '3', 'aps_wo_status', '', 'info', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_wo_status' AND dict_value='3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 5, '已作废', '4', 'aps_wo_status', '', 'danger', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_wo_status' AND dict_value='4');

-- 需求状态
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '待排产', '0', 'aps_demand_status', '', 'warning', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_demand_status' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '已转计划', '1', 'aps_demand_status', '', 'success', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_demand_status' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '已关闭', '2', 'aps_demand_status', '', 'info', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_demand_status' AND dict_value='2');

-- 优先级
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '普通', '0', 'aps_priority', '', 'info', 'Y', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_priority' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '加急', '1', 'aps_priority', '', 'warning', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_priority' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '特急', '2', 'aps_priority', '', 'danger', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_priority' AND dict_value='2');

-- 变更类型
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '内容调整', '1', 'aps_change_type', '', 'info', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_change_type' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '改期', '2', 'aps_change_type', '', 'warning', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_change_type' AND dict_value='2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '改量', '3', 'aps_change_type', '', 'warning', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_change_type' AND dict_value='3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '取消', '4', 'aps_change_type', '', 'danger', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_change_type' AND dict_value='4');

-- 变更业务类型
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '生产计划', '1', 'aps_change_biz', '', 'primary', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_change_biz' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '生产工单', '2', 'aps_change_biz', '', 'info', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_change_biz' AND dict_value='2');

-- =====================================================================
-- 三、菜单权限（计划排程菜单树，号段 21000）
-- =====================================================================

-- 顶级目录：计划排程
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21000, '计划排程', 0, 11, 'aps', NULL, '', '', 1, 0, 'M', '0', '0', '', 'time-range', 'admin', sysdate(), '计划排程管理目录（独立模块）');

-- 待排产需求
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21100, '待排产需求', 21000, 1, 'demand', 'aps/demand/index', '', 'ApsDemand', 1, 0, 'C', '0', '0', 'aps:demand:list', 'list', 'admin', sysdate(), '销售订单同步的待排产需求');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21101, '需求查询', 21100, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:demand:query', '#', 'admin', sysdate(), ''),
(21102, '需求新增', 21100, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:demand:add', '#', 'admin', sysdate(), ''),
(21103, '需求同步', 21100, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:demand:sync', '#', 'admin', sysdate(), '从营销销售订单同步待排产需求'),
(21104, '需求转计划', 21100, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:demand:toplan', '#', 'admin', sysdate(), ''),
(21105, '需求删除', 21100, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:demand:remove', '#', 'admin', sysdate(), ''),
(21106, '需求导出', 21100, 6, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:demand:export', '#', 'admin', sysdate(), '');

-- 生产计划
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21200, '生产计划', 21000, 2, 'plan', 'aps/plan/index', '', 'ApsPlan', 1, 0, 'C', '0', '0', 'aps:plan:list', 'documentation', 'admin', sysdate(), '生产计划编制/调整/下发');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21201, '计划查询', 21200, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:plan:query', '#', 'admin', sysdate(), ''),
(21202, '计划新增', 21200, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:plan:add', '#', 'admin', sysdate(), ''),
(21203, '计划修改', 21200, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:plan:edit', '#', 'admin', sysdate(), ''),
(21204, '计划下发', 21200, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:plan:issue', '#', 'admin', sysdate(), '下发生成生产工单'),
(21205, '计划取消', 21200, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:plan:cancel', '#', 'admin', sysdate(), ''),
(21206, '计划删除', 21200, 6, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:plan:remove', '#', 'admin', sysdate(), ''),
(21207, '计划导出', 21200, 7, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:plan:export', '#', 'admin', sysdate(), '');

-- 生产工单
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21300, '生产工单', 21000, 3, 'wo', 'aps/wo/index', '', 'ApsWorkOrder', 1, 0, 'C', '0', '0', 'aps:wo:list', 'build', 'admin', sysdate(), 'APS 生产工单（下发/进度/工艺引用）');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21301, '工单查询', 21300, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:wo:query', '#', 'admin', sysdate(), ''),
(21302, '工单新增', 21300, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:wo:add', '#', 'admin', sysdate(), ''),
(21303, '工单修改', 21300, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:wo:edit', '#', 'admin', sysdate(), ''),
(21304, '工单关闭', 21300, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:wo:close', '#', 'admin', sysdate(), ''),
(21305, '工单作废', 21300, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:wo:void', '#', 'admin', sysdate(), ''),
(21306, '工单删除', 21300, 6, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:wo:remove', '#', 'admin', sysdate(), ''),
(21307, '工单导出', 21300, 7, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:wo:export', '#', 'admin', sysdate(), '');

-- 生产进度看板
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21400, '生产进度看板', 21000, 4, 'board', 'aps/board/index', '', 'ApsBoard', 1, 0, 'C', '0', '0', 'aps:board:list', 'chart', 'admin', sysdate(), '订单/工单/工序三级进度看板');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21401, '看板查询', 21400, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:board:query', '#', 'admin', sysdate(), '');

-- 变更记录
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21500, '变更记录', 21000, 5, 'change', 'aps/change/index', '', 'ApsChange', 1, 0, 'C', '0', '0', 'aps:change:list', 'log', 'admin', sysdate(), '计划/工单变更留痕');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(21501, '变更查询', 21500, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:change:query', '#', 'admin', sysdate(), ''),
(21502, '变更导出', 21500, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:change:export', '#', 'admin', sysdate(), '');

-- 给 admin 角色分配计划排程菜单权限
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, menu_id FROM sys_menu
WHERE (menu_id BETWEEN 21000 AND 21099)
AND menu_id NOT IN (SELECT menu_id FROM sys_role_menu WHERE role_id = 1);

-- =====================================================================
-- 四、编号规则
-- =====================================================================

INSERT INTO `mk_number_rule` (`rule_code`, `module`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'aps_demand', 'aps', '需求单号', 'XQ', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '', '0', 'admin', sysdate(), '待排产需求单号，每日重置'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='aps_demand');

INSERT INTO `mk_number_rule` (`rule_code`, `module`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'aps_plan', 'aps', '计划编号', 'JH', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '', '0', 'admin', sysdate(), '生产计划编号，每日重置'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='aps_plan');

INSERT INTO `mk_number_rule` (`rule_code`, `module`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'aps_wo', 'aps', 'APS工单号', 'AP', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '', '0', 'admin', sysdate(), 'APS生产工单号（AP前缀，与生产管控mms工单号区分），每日重置'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='aps_wo');
