-- =============================================================
-- 升级脚本 2026-11-28 (3)
-- 仓储物流模块新增：包装管理（基本台账）
-- 幂等可重复执行
-- =============================================================

-- ---------- 1. 包装台账表 ----------
CREATE TABLE IF NOT EXISTS `wms_package` (
  `package_id` bigint NOT NULL AUTO_INCREMENT COMMENT '包装ID',
  `package_code` varchar(50) DEFAULT NULL COMMENT '包装单号',
  `outbound_no` varchar(50) DEFAULT NULL COMMENT '关联出库单号',
  `material_name` varchar(100) NOT NULL COMMENT '产品名称',
  `batch_no` varchar(50) DEFAULT NULL COMMENT '批次号',
  `package_spec` varchar(50) DEFAULT NULL COMMENT '包装规格(如25kg/袋)',
  `package_qty` int NOT NULL DEFAULT 1 COMMENT '包装件数',
  `package_type` varchar(20) DEFAULT NULL COMMENT '包装物类型(1编织袋,2吨袋,3纸箱,4托盘,5缠绕膜,6其他)',
  `total_weight` decimal(12,2) DEFAULT NULL COMMENT '总重量(kg)',
  `package_person` varchar(50) DEFAULT NULL COMMENT '包装人',
  `package_time` datetime DEFAULT NULL COMMENT '包装时间',
  `del_flag` char(1) DEFAULT '0' COMMENT '删除标志(0存在,2删除)',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`package_id`),
  KEY `idx_wms_package_code` (`package_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='包装台账';

-- ---------- 2. 字典：包装物类型 ----------
INSERT INTO `sys_dict_type` (`dict_name`, `dict_type`, `status`, `create_by`, `create_time`, `remark`)
SELECT '包装物类型', 'wms_package_type', '0', 'admin', sysdate(), '仓储物流-包装物类型'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'wms_package_type');

INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 1, '编织袋', '1', 'wms_package_type', '', 'primary', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='wms_package_type' AND dict_value='1');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 2, '吨袋', '2', 'wms_package_type', '', 'success', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='wms_package_type' AND dict_value='2');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 3, '纸箱', '3', 'wms_package_type', '', 'warning', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='wms_package_type' AND dict_value='3');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 4, '托盘', '4', 'wms_package_type', '', 'info', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='wms_package_type' AND dict_value='4');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 5, '缠绕膜', '5', 'wms_package_type', '', 'default', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='wms_package_type' AND dict_value='5');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 6, '其他', '6', 'wms_package_type', '', 'default', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='wms_package_type' AND dict_value='6');

-- ---------- 3. 包装单号编号规则 ----------
INSERT INTO `mk_number_rule` (`rule_code`, `module`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'wms_package', 'wms', '包装单号', 'BZ', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', '0', 'admin', sysdate(), '包装单号，每日重置'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='wms_package');

-- ---------- 4. 菜单（仓储物流下，order 11） ----------
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070120, '包装管理', 2000, 11, 'package', 'wms/package/index', '', '', 1, 0, 'C', '0', '0', 'wms:package:list', 'form', 'admin', sysdate(), '仓储物流-包装管理台账'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070120);

INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070121, '包装台账查询', 9070120, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'wms:package:query', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070121);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070122, '包装台账新增', 9070120, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'wms:package:add', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070122);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070123, '包装台账修改', 9070120, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'wms:package:edit', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070123);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070124, '包装台账删除', 9070120, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'wms:package:remove', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070124);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070125, '包装台账导出', 9070120, 5, '#', '', '', '', 1, 0, 'F', '0', '0', 'wms:package:export', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070125);

-- ---------- 5. 角色授权：所有角色（未删除）统一分配 ----------
INSERT INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT r.role_id, m.menu_id
FROM sys_role r
JOIN sys_menu m ON m.menu_id BETWEEN 9070120 AND 9070125
WHERE r.del_flag = '0'
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id);
