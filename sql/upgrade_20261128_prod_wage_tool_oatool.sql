-- =============================================================
-- 升级脚本 2026-11-28
-- 1. 生产工资（方案A）：生产管控下复制薪酬计件菜单（计件方案+计件报工）
-- 2. 用具管理：mms用具台账（仅台账）
-- 3. 常用工具：协同办公下新增常用工具链接管理
-- 4. 修复：薪酬管理-计件报工菜单组件路径 hr/jjbg/index -> hr/pieceworkRecord/index
-- 幂等可重复执行
-- =============================================================

-- ---------- 1. 用具台账表 ----------
CREATE TABLE IF NOT EXISTS `mms_tool` (
  `tool_id` bigint NOT NULL AUTO_INCREMENT COMMENT '用具ID',
  `tool_code` varchar(50) DEFAULT NULL COMMENT '用具编号',
  `tool_name` varchar(100) NOT NULL COMMENT '用具名称',
  `category` varchar(20) DEFAULT NULL COMMENT '用具分类(1生产用具,2计量器具,3安全防护,4办公用具,5其他)',
  `spec` varchar(100) DEFAULT NULL COMMENT '规格型号',
  `unit` varchar(20) DEFAULT NULL COMMENT '单位',
  `total_qty` int DEFAULT 1 COMMENT '数量',
  `status` varchar(10) DEFAULT '1' COMMENT '用具状态(1在用,2闲置,3维修中,4报废)',
  `keep_location` varchar(100) DEFAULT NULL COMMENT '存放位置',
  `keeper` varchar(50) DEFAULT NULL COMMENT '保管人',
  `purchase_date` date DEFAULT NULL COMMENT '购置日期',
  `price` decimal(12,2) DEFAULT NULL COMMENT '单价',
  `del_flag` char(1) DEFAULT '0' COMMENT '删除标志(0存在,2删除)',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`tool_id`),
  KEY `idx_mms_tool_code` (`tool_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用具台账';

-- ---------- 2. 常用工具表 ----------
CREATE TABLE IF NOT EXISTS `biz_oa_tool` (
  `tool_id` bigint NOT NULL AUTO_INCREMENT COMMENT '工具ID',
  `tool_name` varchar(100) NOT NULL COMMENT '工具名称',
  `category` varchar(20) DEFAULT NULL COMMENT '工具分类(1内部系统,2在线工具,3下载资源,4其他)',
  `tool_url` varchar(500) NOT NULL COMMENT '工具地址',
  `sort_no` int DEFAULT 0 COMMENT '排序号',
  `status` char(1) DEFAULT '0' COMMENT '状态(0启用,1停用)',
  `del_flag` char(1) DEFAULT '0' COMMENT '删除标志(0存在,2删除)',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`tool_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='常用工具';

-- ---------- 3. 字典 ----------
-- 用具分类
INSERT INTO `sys_dict_type` (`dict_name`, `dict_type`, `status`, `create_by`, `create_time`, `remark`)
SELECT '用具分类', 'mms_tool_category', '0', 'admin', sysdate(), '生产管控-用具分类'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'mms_tool_category');

INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 1, '生产用具', '1', 'mms_tool_category', '', 'primary', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mms_tool_category' AND dict_value='1');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 2, '计量器具', '2', 'mms_tool_category', '', 'success', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mms_tool_category' AND dict_value='2');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 3, '安全防护', '3', 'mms_tool_category', '', 'warning', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mms_tool_category' AND dict_value='3');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 4, '办公用具', '4', 'mms_tool_category', '', 'info', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mms_tool_category' AND dict_value='4');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 5, '其他', '5', 'mms_tool_category', '', 'default', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mms_tool_category' AND dict_value='5');

-- 用具状态
INSERT INTO `sys_dict_type` (`dict_name`, `dict_type`, `status`, `create_by`, `create_time`, `remark`)
SELECT '用具状态', 'mms_tool_status', '0', 'admin', sysdate(), '生产管控-用具状态'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'mms_tool_status');

INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 1, '在用', '1', 'mms_tool_status', '', 'success', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mms_tool_status' AND dict_value='1');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 2, '闲置', '2', 'mms_tool_status', '', 'info', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mms_tool_status' AND dict_value='2');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 3, '维修中', '3', 'mms_tool_status', '', 'warning', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mms_tool_status' AND dict_value='3');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 4, '报废', '4', 'mms_tool_status', '', 'danger', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mms_tool_status' AND dict_value='4');

-- 常用工具分类
INSERT INTO `sys_dict_type` (`dict_name`, `dict_type`, `status`, `create_by`, `create_time`, `remark`)
SELECT '常用工具分类', 'oa_tool_category', '0', 'admin', sysdate(), '协同办公-常用工具分类'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'oa_tool_category');

INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 1, '内部系统', '1', 'oa_tool_category', '', 'primary', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='oa_tool_category' AND dict_value='1');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 2, '在线工具', '2', 'oa_tool_category', '', 'success', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='oa_tool_category' AND dict_value='2');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 3, '下载资源', '3', 'oa_tool_category', '', 'warning', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='oa_tool_category' AND dict_value='3');
INSERT INTO `sys_dict_data` (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`, `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 4, '其他', '4', 'oa_tool_category', '', 'info', 'N', '0', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='oa_tool_category' AND dict_value='4');

-- ---------- 4. 用具编号规则 ----------
INSERT INTO `mk_number_rule` (`rule_code`, `module`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'mms_tool', 'mms', '用具编号', 'GJ', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', '0', 'admin', sysdate(), '用具编号，每日重置'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='mms_tool');

-- ---------- 5. 菜单 ----------
-- 修复薪酬管理-计件报工组件路径错误
UPDATE `sys_menu` SET `component` = 'hr/pieceworkRecord/index'
WHERE `menu_id` = 9064784 AND `component` = 'hr/jjbg/index';

-- 5.1 生产工资目录（生产管控下，方案A复用薪酬计件页面与权限）
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070001, '生产工资', 5000, 11, 'prodwage', NULL, '', '', 1, 0, 'M', '0', '0', '', 'money', 'admin', sysdate(), '生产管控-生产工资'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070001);

-- 计件方案
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070002, '计件方案', 9070001, 1, 'pieceworkPlan', 'hr/pieceworkPlan/index', '', '', 1, 0, 'C', '0', '0', 'hr:piecework:list', 'component', 'admin', sysdate(), '生产工资-计件方案（复用薪酬页面）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070002);

INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070003, '计件方案查询', 9070002, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'hr:piecework:query', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070003);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070004, '计件方案新增', 9070002, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'hr:piecework:add', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070004);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070005, '计件方案修改', 9070002, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'hr:piecework:edit', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070005);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070006, '计件方案删除', 9070002, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'hr:piecework:remove', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070006);

-- 计件报工
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070007, '计件报工', 9070001, 2, 'pieceworkRecord', 'hr/pieceworkRecord/index', '', '', 1, 0, 'C', '0', '0', 'hr:piecework:list', 'form', 'admin', sysdate(), '生产工资-计件报工（复用薪酬页面）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070007);

INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070008, '计件报工查询', 9070007, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'hr:piecework:query', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070008);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070009, '计件报工新增', 9070007, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'hr:piecework:add', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070009);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070010, '计件报工修改', 9070007, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'hr:piecework:edit', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070010);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070011, '计件报工删除', 9070007, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'hr:piecework:remove', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070011);

-- 5.2 用具管理（生产管控下）
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070012, '用具管理', 5000, 12, 'tool', 'mms/tool/index', '', '', 1, 0, 'C', '0', '0', 'mms:tool:list', 'tool', 'admin', sysdate(), '生产管控-用具台账'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070012);

INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070013, '用具台账查询', 9070012, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'mms:tool:query', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070013);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070014, '用具台账新增', 9070012, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'mms:tool:add', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070014);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070015, '用具台账修改', 9070012, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'mms:tool:edit', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070015);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070016, '用具台账删除', 9070012, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'mms:tool:remove', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070016);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070017, '用具台账导出', 9070012, 5, '#', '', '', '', 1, 0, 'F', '0', '0', 'mms:tool:export', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070017);

-- 5.3 常用工具（协同办公下）
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070020, '常用工具', 9064000, 11, 'tool', 'oa/tool/index', '', '', 1, 0, 'C', '0', '0', 'oa:tool:list', 'link', 'admin', sysdate(), '协同办公-常用工具'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070020);

INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070021, '常用工具查询', 9070020, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'oa:tool:query', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070021);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070022, '常用工具新增', 9070020, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'oa:tool:add', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070022);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070023, '常用工具修改', 9070020, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'oa:tool:edit', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070023);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070024, '常用工具删除', 9070020, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'oa:tool:remove', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070024);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070025, '常用工具导出', 9070020, 5, '#', '', '', '', 1, 0, 'F', '0', '0', 'oa:tool:export', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070025);

-- ---------- 6. 角色授权：所有角色（未删除）统一分配三个新菜单 ----------
INSERT INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT r.role_id, m.menu_id
FROM sys_role r
JOIN sys_menu m ON m.menu_id BETWEEN 9070001 AND 9070025 AND m.menu_type IN ('M','C','F')
WHERE r.del_flag = '0'
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id);
