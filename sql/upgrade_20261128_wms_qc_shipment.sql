-- =============================================================
-- 升级脚本 2026-11-28 (2)
-- 仓储物流模块补充：
-- 1. 出库质检：复制 QMS 检验任务菜单（组件 qms/task/index，路由预置 inspType=OQC 仅显示出货检验）
-- 2. 发货管理：复制营销模块发货管理菜单（组件 mk/shipment/index，权限复用 marketing:shipment:*）
-- 前置：需前端页面 qms/task/index.vue 支持 route.query.inspType 预置筛选（已修改）
-- 幂等可重复执行
-- =============================================================

-- ---------- 1. 出库质检 ----------
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070100, '出库质检', 2000, 9, 'outQc', 'qms/task/index', 'inspType=OQC', '', 1, 0, 'C', '0', '0', 'qms:task:list', 'validCode', 'admin', sysdate(), '仓储物流-出库质检（复用QMS检验任务页面，预置出货检验OQC）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070100);

INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070101, '出库质检查询', 9070100, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'qms:task:query', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070101);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070102, '出库质检录入', 9070100, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'qms:task:inspect', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070102);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070103, '出库质检导出', 9070100, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'qms:task:export', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070103);

-- ---------- 2. 发货管理 ----------
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070110, '发货管理', 2000, 10, 'shipment', 'mk/shipment/index', '', '', 1, 0, 'C', '0', '0', 'marketing:shipment:list', 'shopping', 'admin', sysdate(), '仓储物流-发货管理（复用营销发货管理页面）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070110);

INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070111, '发货查询', 9070110, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'marketing:shipment:query', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070111);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070112, '发货新增', 9070110, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'marketing:shipment:add', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070112);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070113, '发货修改', 9070110, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'marketing:shipment:edit', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070113);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070114, '发货删除', 9070110, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'marketing:shipment:remove', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070114);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070115, '发货导出', 9070110, 5, '#', '', '', '', 1, 0, 'F', '0', '0', 'marketing:shipment:export', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070115);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070116, '发货确认', 9070110, 6, '#', '', '', '', 1, 0, 'F', '0', '0', 'marketing:shipment:deliver', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070116);
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 9070117, '发货签收', 9070110, 7, '#', '', '', '', 1, 0, 'F', '0', '0', 'marketing:shipment:receive', '#', 'admin', sysdate(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9070117);

-- ---------- 3. 角色授权：所有角色（未删除）统一分配 ----------
INSERT INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT r.role_id, m.menu_id
FROM sys_role r
JOIN sys_menu m ON m.menu_id BETWEEN 9070100 AND 9070117
WHERE r.del_flag = '0'
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id);

-- ---------- 4. 菜单顺序调整：仓储统计分析排在编码规则之前 ----------
UPDATE `sys_menu` SET `order_num` = 88 WHERE `menu_id` = 9064709 AND `order_num` <> 88;
