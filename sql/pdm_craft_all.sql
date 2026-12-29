-- =====================================================================
-- PDM 工艺设计（研发管理-工艺设计）模块 一体化脚本（pdm_craft_all.sql）
-- 四段式：一、业务表 DDL；二、字典；三、菜单权限（20000 段）；四、编号规则
-- 可重复执行：DROP TABLE IF EXISTS + WHERE NOT EXISTS 防重
-- 依据：合同清单“研发管理”模块；实施方案第15页四项组件
-- （工艺档案库、版本管理、工艺查询、工艺与工单关联）
-- =====================================================================

-- =====================================================================
-- 一、业务表 DDL
-- =====================================================================

-- 1. 工艺档案表（工艺档案库主表：工艺方案/加工参数/操作规范的聚合入口，一档多版本）
DROP TABLE IF EXISTS `pdm_craft`;
CREATE TABLE `pdm_craft` (
  `craft_id`     BIGINT(20)   NOT NULL AUTO_INCREMENT COMMENT '工艺档案ID',
  `craft_no`     VARCHAR(64)  NOT NULL                COMMENT '工艺编号（pdm_craft 规则自动生成）',
  `craft_name`   VARCHAR(128) NOT NULL                COMMENT '工艺名称',
  `craft_type`   VARCHAR(10)  DEFAULT '1'             COMMENT '工艺类型（字典 pdm_craft_type：1=量产工艺,2=试制工艺）',
  `product_id`   BIGINT(20)   DEFAULT NULL            COMMENT '产品档案ID（pdm_product）',
  `product_code` VARCHAR(64)  DEFAULT ''              COMMENT '产品编码（冗余，工单按此引用生效工艺）',
  `product_name` VARCHAR(128) DEFAULT ''              COMMENT '产品名称（冗余）',
  `version_no`   VARCHAR(32)  DEFAULT ''              COMMENT '当前生效版本号（V1.0，发布时回填）',
  `craft_status` VARCHAR(10)  DEFAULT '0'             COMMENT '工艺状态（字典 pdm_craft_status：0=编制中,1=已发布,2=已停用）',
  `file_url`     VARCHAR(500) DEFAULT ''              COMMENT '工艺文件附件（Word/PDF，最新版本文件）',
  `publish_time` DATETIME     DEFAULT NULL            COMMENT '发布时间',
  `publish_by`   VARCHAR(64)  DEFAULT ''              COMMENT '发布人',
  `dept_id`      BIGINT(20)   DEFAULT NULL            COMMENT '部门ID（数据权限，BizDeptFillAspect 自动填充）',
  `del_flag`     CHAR(1)      DEFAULT '0'             COMMENT '删除标志（0=存在,2=删除）',
  `create_by`    VARCHAR(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`  DATETIME                             COMMENT '创建时间',
  `update_by`    VARCHAR(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`  DATETIME                             COMMENT '更新时间',
  `remark`       VARCHAR(500) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`craft_id`),
  UNIQUE KEY `uk_pdm_craft_no` (`craft_no`),
  KEY `idx_craft_product` (`product_code`),
  KEY `idx_craft_status` (`craft_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工艺档案表';

-- 2. 加工参数明细表（结构化工艺参数：字段级维护，非仅附件）
DROP TABLE IF EXISTS `pdm_craft_param`;
CREATE TABLE `pdm_craft_param` (
  `param_id`     BIGINT(20)   NOT NULL AUTO_INCREMENT COMMENT '参数ID',
  `craft_id`     BIGINT(20)   NOT NULL                COMMENT '工艺档案ID',
  `process_name` VARCHAR(128) NOT NULL                COMMENT '工序名称（如清洗/切分/烘干/萃取/包装）',
  `param_key`    VARCHAR(128) NOT NULL                COMMENT '参数名称（如温度/时间/转速/配比）',
  `param_value`  VARCHAR(128) DEFAULT ''              COMMENT '参数值（如 65/30min/120r）',
  `unit`         VARCHAR(32)  DEFAULT ''              COMMENT '参数单位（℃/min/rpm 等）',
  `tolerance`    VARCHAR(64)  DEFAULT ''              COMMENT '允差范围（如 ±2）',
  `order_num`    INT(4)       DEFAULT 0               COMMENT '排序号',
  `remark`       VARCHAR(500) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`param_id`),
  KEY `idx_param_craft` (`craft_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工艺加工参数明细表';

-- 3. 操作规范明细表（结构化操作规范：按工序维护，线上直接可读）
DROP TABLE IF EXISTS `pdm_craft_spec`;
CREATE TABLE `pdm_craft_spec` (
  `spec_id`      BIGINT(20)    NOT NULL AUTO_INCREMENT COMMENT '规范ID',
  `craft_id`     BIGINT(20)    NOT NULL                COMMENT '工艺档案ID',
  `process_name` VARCHAR(128)  NOT NULL                COMMENT '工序名称',
  `spec_content` VARCHAR(2000) DEFAULT ''              COMMENT '操作规范内容（分步说明）',
  `order_num`    INT(4)        DEFAULT 0               COMMENT '排序号',
  `remark`       VARCHAR(500)  DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`spec_id`),
  KEY `idx_spec_craft` (`craft_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工艺操作规范明细表';

-- =====================================================================
-- 二、字典
-- =====================================================================

-- 字典类型
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '工艺状态', 'pdm_craft_status', '0', 'admin', sysdate(), '工艺设计模块：工艺档案状态'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'pdm_craft_status');

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '工艺类型', 'pdm_craft_type', '0', 'admin', sysdate(), '工艺设计模块：工艺类型'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'pdm_craft_type');

-- 字典数据：工艺状态
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '编制中', '0', 'pdm_craft_status', '', 'info', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_craft_status' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '已发布', '1', 'pdm_craft_status', '', 'success', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_craft_status' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '已停用', '2', 'pdm_craft_status', '', 'danger', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_craft_status' AND dict_value='2');

-- 字典数据：工艺类型
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '量产工艺', '1', 'pdm_craft_type', '', 'primary', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_craft_type' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '试制工艺', '2', 'pdm_craft_type', '', 'warning', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_craft_type' AND dict_value='2');

-- 复用版本管理：pdm_version_biz_type 追加“工艺档案”
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '工艺档案', '4', 'pdm_version_biz_type', '', 'warning', 'N', '0', 'admin', sysdate(), '工艺设计模块'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_version_biz_type' AND dict_value='4');

-- 版本生效依据：追加“工艺发布”
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '工艺发布', '3', 'pdm_version_effect_basis', '', 'success', 'N', '0', 'admin', sysdate(), '工艺设计模块'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pdm_version_effect_basis' AND dict_value='3');

-- =====================================================================
-- 三、菜单权限（工艺设计菜单树，号段 20000）
-- =====================================================================

-- 顶级目录：工艺设计（研发管理-工艺设计）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(20000, '工艺设计', 0, 10, 'craft', NULL, '', '', 1, 0, 'M', '0', '0', '', 'form', 'admin', sysdate(), '工艺设计管理目录（研发管理-工艺设计）');

-- 工艺档案
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(20100, '工艺档案', 20000, 1, 'archive', 'pdm/craft/index', '', 'PdmCraft', 1, 0, 'C', '0', '0', 'pdm:craft:list', 'documentation', 'admin', sysdate(), '工艺档案菜单：工艺方案/加工参数/操作规范');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) VALUES
(20101, '工艺档案查询', 20100, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:craft:query', '#', 'admin', sysdate(), ''),
(20102, '工艺档案新增', 20100, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:craft:add', '#', 'admin', sysdate(), ''),
(20103, '工艺档案修改', 20100, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:craft:edit', '#', 'admin', sysdate(), ''),
(20104, '工艺档案删除', 20100, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:craft:remove', '#', 'admin', sysdate(), ''),
(20105, '工艺档案导出', 20100, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:craft:export', '#', 'admin', sysdate(), ''),
(20106, '工艺发布', 20100, 6, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:craft:publish', '#', 'admin', sysdate(), '发布后生成生效版本，车间/工单可引用'),
(20107, '工艺停用', 20100, 7, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:craft:disable', '#', 'admin', sysdate(), ''),
(20108, '工艺恢复', 20100, 8, '', '', '', '', 1, 0, 'F', '0', '0', 'pdm:craft:enable', '#', 'admin', sysdate(), '');

-- 给 admin 角色分配工艺设计菜单权限
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, menu_id FROM sys_menu
WHERE (menu_id BETWEEN 20000 AND 20099)
AND menu_id NOT IN (SELECT menu_id FROM sys_role_menu WHERE role_id = 1);

-- =====================================================================
-- 四、编号规则
-- =====================================================================

-- 编号规则初始化（module='pdm'，取号经 IMkNumberRuleService.generateNumber）
INSERT INTO `mk_number_rule` (`rule_code`, `module`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'pdm_craft', 'pdm', '工艺编号', 'GY', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '', '0', 'admin', sysdate(), '工艺档案编号，每日重置'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='pdm_craft');
