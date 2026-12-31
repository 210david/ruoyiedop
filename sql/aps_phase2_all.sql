-- =====================================================================
-- 计划排程模块 补齐开发脚本（aps_phase2_all.sql）
-- 依据：《计划排程模块差距分析与改造建议》四、方案A功能改造清单
--   第3条 变更通知生产/仓储/采购岗位（站内待办）——落消息中心（代码层实现）
--   第6条 物料需求联动（工单带物料需求，仓储领料/采购缺口线索）
--   第7条 独立角色权限（计划员）
-- 幂等可重复执行
-- =====================================================================

-- =====================================================================
-- 一、业务表：工单物料需求表
-- =====================================================================
DROP TABLE IF EXISTS `aps_wo_material`;
CREATE TABLE `aps_wo_material` (
  `material_req_id` BIGINT(20)  NOT NULL AUTO_INCREMENT COMMENT '需求ID',
  `wo_id`           BIGINT(20)  NOT NULL                COMMENT '工单ID（aps_work_order）',
  `wo_no`           VARCHAR(64) DEFAULT ''              COMMENT '工单号（冗余）',
  `material_id`     BIGINT(20)  DEFAULT NULL            COMMENT '物料/产品档案ID',
  `material_code`   VARCHAR(64) NOT NULL                COMMENT '物料编码',
  `material_name`   VARCHAR(128) DEFAULT ''             COMMENT '物料名称',
  `spec_model`      VARCHAR(128) DEFAULT ''             COMMENT '规格型号',
  `unit`            VARCHAR(32) DEFAULT ''              COMMENT '单位',
  `require_qty`     DECIMAL(18,6) NOT NULL DEFAULT 0    COMMENT '需求数量（按工单数量×单耗）',
  `issued_qty`      DECIMAL(18,6) DEFAULT 0             COMMENT '已领数量（仓储回写）',
  `require_status`  VARCHAR(10) DEFAULT '0'             COMMENT '状态（字典 aps_material_status：0=待领料,1=部分领料,2=已领齐,3=缺口预警）',
  `source_type`     VARCHAR(10) DEFAULT '1'             COMMENT '来源（字典 aps_material_source：1=工单自动展开,2=手工补充）',
  `del_flag`        CHAR(1)     DEFAULT '0'             COMMENT '删除标志（0=存在,2=删除）',
  `create_by`       VARCHAR(64) DEFAULT ''              COMMENT '创建者',
  `create_time`     DATETIME                            COMMENT '创建时间',
  `update_by`       VARCHAR(64) DEFAULT ''              COMMENT '更新者',
  `update_time`     DATETIME                            COMMENT '更新时间',
  `remark`          VARCHAR(500) DEFAULT NULL           COMMENT '备注',
  PRIMARY KEY (`material_req_id`),
  KEY `idx_wom_wo` (`wo_id`),
  KEY `idx_wom_material` (`material_code`),
  KEY `idx_wom_status` (`require_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='APS工单物料需求表（排程→仓储/采购联动）';

-- =====================================================================
-- 二、字典
-- =====================================================================
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '物料需求状态', 'aps_material_status', '0', 'admin', sysdate(), '计划排程模块：工单物料需求状态' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'aps_material_status');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '待领料', '0', 'aps_material_status', '', 'info', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_material_status' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '部分领料', '1', 'aps_material_status', '', 'warning', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_material_status' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '已领齐', '2', 'aps_material_status', '', 'success', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_material_status' AND dict_value='2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '缺口预警', '3', 'aps_material_status', '', 'danger', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_material_status' AND dict_value='3');

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '物料需求来源', 'aps_material_source', '0', 'admin', sysdate(), '计划排程模块：物料需求来源' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'aps_material_source');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '工单自动展开', '1', 'aps_material_source', '', 'primary', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_material_source' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '手工补充', '2', 'aps_material_source', '', 'info', 'N', '0', 'admin', sysdate(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='aps_material_source' AND dict_value='2');

-- =====================================================================
-- 三、菜单权限（21600+，挂在计划排程 21000 下）
-- =====================================================================
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 21600, '物料需求', 21000, 6, 'material', 'aps/material/index', '', 'ApsMaterial', 1, 0, 'C', '0', '0', 'aps:material:list', 'shopping', 'admin', sysdate(), '工单物料需求：仓储领料联动/采购缺口线索' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 21600);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 21601, '物料需求查询', 21600, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:material:query', '#', 'admin', sysdate(), '物料需求按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 21601);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 21602, '物料需求新增', 21600, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:material:add', '#', 'admin', sysdate(), '手工补充物料需求' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 21602);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 21603, '物料需求修改', 21600, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:material:edit', '#', 'admin', sysdate(), '物料需求按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 21603);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 21604, '物料需求删除', 21600, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:material:remove', '#', 'admin', sysdate(), '物料需求按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 21604);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 21605, '物料需求导出', 21600, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:material:export', '#', 'admin', sysdate(), '物料需求按钮' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 21605);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 21606, '领料回写', 21600, 6, '', '', '', '', 1, 0, 'F', '0', '0', 'aps:material:issue', '#', 'admin', sysdate(), '仓储领料数量回写与缺口预警' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 21606);

-- admin 授权
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id BETWEEN 21600 AND 21699
AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = 1 AND rm.menu_id = m.menu_id);

-- =====================================================================
-- 四、角色：计划员（独立角色权限）
-- =====================================================================
INSERT INTO sys_role (role_name, role_key, role_sort, data_scope, status, create_by, create_time, remark)
SELECT '计划员', 'aps_planner', 32, '4', '0', 'admin', sysdate(), '计划排程：生产计划编制、调整、下发、进度跟踪' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_role WHERE role_key = 'aps_planner');

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id FROM sys_role r CROSS JOIN sys_menu m
WHERE r.role_key = 'aps_planner'
AND m.menu_id BETWEEN 21000 AND 21699
AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id);

-- =====================================================================
-- 五、复核
-- =====================================================================
SELECT menu_id, menu_name, component FROM sys_menu WHERE menu_id BETWEEN 21600 AND 21699 ORDER BY menu_id;
SELECT role_id, role_name, role_key FROM sys_role WHERE role_key = 'aps_planner';
