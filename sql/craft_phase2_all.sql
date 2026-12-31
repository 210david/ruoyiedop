-- =====================================================================
-- 研发管理（工艺设计）模块 补齐开发脚本（craft_phase2_all.sql）
-- 依据：《研发管理（工艺设计）模块开发功能方案》
--   3.1 工艺路线（按产品维护工序序列+标准工时）
--   3.3 工艺参数模板（按产品线自定义参数模板）
--   3.4 工艺知识库（检索/复制为草稿/方案对比）
--   3.5 历史工艺文档批量导入
--   发布→协同办公待办推送
-- 幂等可重复执行：DROP TABLE IF EXISTS + INSERT...SELECT FROM DUAL WHERE NOT EXISTS
-- =====================================================================

-- =====================================================================
-- 一、业务表 DDL
-- =====================================================================

-- 1. 工艺路线头表（按产品维护工序序列）
DROP TABLE IF EXISTS `pdm_craft_routing`;
CREATE TABLE `pdm_craft_routing` (
  `routing_id`   BIGINT(20)   NOT NULL AUTO_INCREMENT COMMENT '工艺路线ID',
  `routing_no`   VARCHAR(64)  NOT NULL                COMMENT '路线编号（pdm_routing 规则自动生成）',
  `routing_name` VARCHAR(128) NOT NULL                COMMENT '路线名称',
  `product_id`   BIGINT(20)   DEFAULT NULL            COMMENT '产品档案ID（pdm_product）',
  `product_code` VARCHAR(64)  DEFAULT ''              COMMENT '产品编码（冗余）',
  `product_name` VARCHAR(128) DEFAULT ''              COMMENT '产品名称（冗余）',
  `version_no`   VARCHAR(32)  DEFAULT 'V1.0'          COMMENT '版本号',
  `routing_status` VARCHAR(10) DEFAULT '0'            COMMENT '状态（字典 pdm_routing_status：0=编制中,1=已发布,2=已停用）',
  `remark`       VARCHAR(500) DEFAULT NULL            COMMENT '备注',
  `dept_id`      BIGINT(20)   DEFAULT NULL            COMMENT '部门ID（数据权限）',
  `del_flag`     CHAR(1)      DEFAULT '0'             COMMENT '删除标志（0=存在,2=删除）',
  `create_by`    VARCHAR(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`  DATETIME                             COMMENT '创建时间',
  `update_by`    VARCHAR(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`  DATETIME                             COMMENT '更新时间',
  PRIMARY KEY (`routing_id`),
  UNIQUE KEY `uk_pdm_routing_no` (`routing_no`),
  KEY `idx_routing_product` (`product_code`),
  KEY `idx_routing_status` (`routing_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工艺路线头表（研发管理-工艺设计）';

-- 2. 工艺路线明细表（每行一道工序，含标准工时与良率）
DROP TABLE IF EXISTS `pdm_craft_routing_line`;
CREATE TABLE `pdm_craft_routing_line` (
  `line_id`       BIGINT(20)    NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `routing_id`    BIGINT(20)    NOT NULL                COMMENT '工艺路线ID',
  `op_seq`        INT(4)        NOT NULL                COMMENT '工序顺序（10,20,30…）',
  `process_name`  VARCHAR(128)  NOT NULL                COMMENT '工序名称（如 清洗/切分/烘干/萃取/包装）',
  `standard_hours` DECIMAL(10,2) DEFAULT NULL           COMMENT '标准工时（小时/单件）',
  `prepare_hours` DECIMAL(10,2) DEFAULT NULL           COMMENT '准备工时（小时）',
  `yield_rate`    DECIMAL(8,4)  DEFAULT NULL            COMMENT '良率%（计划展开用）',
  `operation_desc` VARCHAR(500) DEFAULT NULL            COMMENT '工序说明',
  `remark`        VARCHAR(500)  DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`line_id`),
  KEY `idx_rline_routing` (`routing_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工艺路线明细表（每行一道工序）';

-- 3. 工艺参数模板表（按产品线自定义参数模板，编制档案时引用）
DROP TABLE IF EXISTS `pdm_craft_param_template`;
CREATE TABLE `pdm_craft_param_template` (
  `template_id`   BIGINT(20)   NOT NULL AUTO_INCREMENT COMMENT '模板ID',
  `template_no`   VARCHAR(64)  NOT NULL                COMMENT '模板编号（pdm_ptpl 规则自动生成）',
  `template_name` VARCHAR(128) NOT NULL                COMMENT '模板名称（如 姜粉线烘干参数模板）',
  `product_line`  VARCHAR(64)  DEFAULT ''              COMMENT '适用产品线（姜粉/姜片/姜精油/日化）',
  `process_name`  VARCHAR(128) NOT NULL                COMMENT '工序名称',
  `param_key`     VARCHAR(128) NOT NULL                COMMENT '参数名称（温度/时间/转速/配比）',
  `param_value`   VARCHAR(128) DEFAULT ''              COMMENT '默认参数值',
  `unit`          VARCHAR(32)  DEFAULT ''              COMMENT '参数单位（℃/min/rpm）',
  `tolerance`     VARCHAR(64)  DEFAULT ''              COMMENT '允差范围（±2）',
  `is_required`   CHAR(1)      DEFAULT '0'             COMMENT '是否必填（0=否,1=是）',
  `sort_num`      INT(4)       DEFAULT 0               COMMENT '排序号',
  `remark`        VARCHAR(500) DEFAULT NULL            COMMENT '备注',
  `dept_id`       BIGINT(20)   DEFAULT NULL            COMMENT '部门ID（数据权限）',
  `del_flag`      CHAR(1)      DEFAULT '0'             COMMENT '删除标志（0=存在,2=删除）',
  `create_by`     VARCHAR(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`   DATETIME                             COMMENT '创建时间',
  `update_by`     VARCHAR(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`   DATETIME                             COMMENT '更新时间',
  PRIMARY KEY (`template_id`),
  UNIQUE KEY `uk_pdm_ptpl_no` (`template_no`),
  KEY `idx_ptpl_line` (`product_line`),
  KEY `idx_ptpl_process` (`process_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工艺参数模板表（按产品线自定义）';

-- =====================================================================
-- 二、字典
-- =====================================================================
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '工艺路线状态', 'pdm_routing_status', '0', 'admin', sysdate(), '工艺设计模块：工艺路线状态'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'pdm_routing_status');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '编制中', '0', 'pdm_routing_status', '', 'info', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_routing_status' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '已发布', '1', 'pdm_routing_status', '', 'success', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_routing_status' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '已停用', '2', 'pdm_routing_status', '', 'danger', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_routing_status' AND dict_value='2');

-- =====================================================================
-- 三、菜单权限（号段 20120+，挂在工艺设计 20000 下）
-- INSERT ... SELECT ... FROM DUAL WHERE NOT EXISTS 幂等写法
-- =====================================================================

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20120, '工艺路线', 20000, 2, 'routing', 'pdm/craftRouting/index', '', 'PdmCraftRouting', 1, 0, 'C', '0', '0', 'pdm:routing:list', 'tree', 'admin', sysdate(), '按产品维护工序序列与标准工时' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20120);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20121, '工艺路线查询', 20120, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:routing:query', '#', 'admin', sysdate(), '工艺路线按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20121);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20122, '工艺路线新增', 20120, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:routing:add', '#', 'admin', sysdate(), '工艺路线按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20122);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20123, '工艺路线修改', 20120, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:routing:edit', '#', 'admin', sysdate(), '工艺路线按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20123);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20124, '工艺路线删除', 20120, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:routing:remove', '#', 'admin', sysdate(), '工艺路线按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20124);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20125, '工艺路线导出', 20120, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:routing:export', '#', 'admin', sysdate(), '工艺路线按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20125);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20126, '工艺路线发布', 20120, 6, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:routing:publish', '#', 'admin', sysdate(), '工艺路线按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20126);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20130, '工艺参数模板', 20000, 3, 'paramTemplate', 'pdm/craftParamTemplate/index', '', 'PdmCraftParamTemplate', 1, 0, 'C', '0', '0', 'pdm:ptpl:list', 'component', 'admin', sysdate(), '按产品线自定义参数模板' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20130);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20131, '参数模板查询', 20130, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:ptpl:query', '#', 'admin', sysdate(), '参数模板按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20131);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20132, '参数模板新增', 20130, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:ptpl:add', '#', 'admin', sysdate(), '参数模板按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20132);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20133, '参数模板修改', 20130, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:ptpl:edit', '#', 'admin', sysdate(), '参数模板按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20133);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20134, '参数模板删除', 20130, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:ptpl:remove', '#', 'admin', sysdate(), '参数模板按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20134);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20135, '参数模板导出', 20130, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:ptpl:export', '#', 'admin', sysdate(), '参数模板按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20135);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20140, '工艺知识库', 20000, 4, 'knowledge', 'pdm/craftKnowledge/index', '', 'PdmCraftKnowledge', 1, 0, 'C', '0', '0', 'pdm:knowledge:list', 'education', 'admin', sysdate(), '工艺检索/复制为草稿/方案对比' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20140);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20141, '知识库查询', 20140, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:knowledge:query', '#', 'admin', sysdate(), '知识库按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20141);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20142, '知识库复制', 20140, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:knowledge:copy', '#', 'admin', sysdate(), '复制历史工艺为新草稿' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20142);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 20150, '工艺导入', 20100, 9, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:craft:import', '#', 'admin', sysdate(), '历史工艺文档批量导入' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 20150);

-- admin 角色授权（幂等）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id BETWEEN 20120 AND 20159
AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = 1 AND rm.menu_id = m.menu_id);

-- =====================================================================
-- 四、角色：工艺工程师/工艺主管
-- =====================================================================
INSERT INTO sys_role (role_name, role_key, role_sort, data_scope, status, create_by, create_time, remark)
SELECT '工艺工程师', 'craft_engineer', 30, '4', '0', 'admin', sysdate(), '研发管理-工艺设计：工艺档案编制、修订、版本发布' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_role WHERE role_key = 'craft_engineer');

INSERT INTO sys_role (role_name, role_key, role_sort, data_scope, status, create_by, create_time, remark)
SELECT '工艺主管', 'craft_director', 31, '4', '0', 'admin', sysdate(), '研发管理-工艺设计：工艺审核、定稿、发布审批' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_role WHERE role_key = 'craft_director');

-- 两角色授权工艺设计菜单（20000 段全部）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id FROM sys_role r CROSS JOIN sys_menu m
WHERE r.role_key IN ('craft_engineer','craft_director')
AND m.menu_id BETWEEN 20000 AND 20159
AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id);

-- =====================================================================
-- 四·补、编号规则（工艺路线 GX / 参数模板 MB，纳入工艺设计编码规则页面管理）
-- =====================================================================
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, current_date_str, connector, status, create_by, create_time, remark)
SELECT 'pdm_routing', 'pdm_craft', '工艺路线编号', 'GX', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '', '0', 'admin', sysdate(), '工艺路线编号，每日重置' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='pdm_routing');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, current_date_str, connector, status, create_by, create_time, remark)
SELECT 'pdm_ptpl', 'pdm_craft', '参数模板编号', 'MB', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '', '0', 'admin', sysdate(), '工艺参数模板编号，每日重置' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='pdm_ptpl');

-- 历史库纠正：这三条规则可能已按旧 module='pdm' 播种，统一归到工艺设计
UPDATE mk_number_rule SET module = 'pdm_craft' WHERE rule_code IN ('pdm_routing', 'pdm_ptpl', 'pdm_craft') AND module <> 'pdm_craft';

-- =====================================================================
-- 五、复核
-- =====================================================================
SELECT menu_id, menu_name, component FROM sys_menu WHERE menu_id BETWEEN 20120 AND 20159 ORDER BY menu_id;
SELECT role_id, role_name, role_key FROM sys_role WHERE role_key IN ('craft_engineer','craft_director');

-- =====================================================================
-- 六、工艺路线同步生产管控所需表结构（幂等；新库初始化时执行）
--     同步业务逻辑见代码：PdmCraftRoutingServiceImpl.syncToMms → MmsRouteServiceImpl.receiveRouting
-- =====================================================================
SET @s1 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mms_route` ADD COLUMN `source_no` VARCHAR(50) DEFAULT NULL COMMENT ''来源编号（工艺设计下发=GX开头路线编号，本模块创建=NULL）'' AFTER `remark`', 'SELECT 1') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mms_route' AND COLUMN_NAME = 'source_no');
PREPARE stmt_s1 FROM @s1; EXECUTE stmt_s1; DEALLOCATE PREPARE stmt_s1;

SET @s2 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mms_route` ADD INDEX `idx_mms_route_source_no` (`source_no`)', 'SELECT 1') FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mms_route' AND INDEX_NAME = 'idx_mms_route_source_no');
PREPARE stmt_s2 FROM @s2; EXECUTE stmt_s2; DEALLOCATE PREPARE stmt_s2;

SET @s3 = (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `pdm_craft_routing` ADD COLUMN `sync_route_id` BIGINT DEFAULT NULL COMMENT ''同步到生产管控的路线ID（mms_route.route_id，未同步=NULL）'' AFTER `remark`', 'SELECT 1') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pdm_craft_routing' AND COLUMN_NAME = 'sync_route_id');
PREPARE stmt_s3 FROM @s3; EXECUTE stmt_s3; DEALLOCATE PREPARE stmt_s3;
