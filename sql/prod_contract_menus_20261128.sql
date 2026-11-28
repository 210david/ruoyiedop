-- ============================================================
-- 合同验收：新增「生产管理」「车间执行」两个顶级菜单
-- 复用生产管控现有页面（仅新增菜单入口，不新增代码）
-- 合同 78-81 生产管理：客户档案管理/生产计划管理/生产订单管理/进度追踪管理
-- 合同 82-88 车间执行：生产派工管理/APS智能排产/工序任务管理/生产报工管理/车间物料管理/生产返工管理/生产统计管理
-- ============================================================

-- 幂等清理
DELETE FROM sys_role_menu WHERE menu_id BETWEEN 90660001 AND 90669999;
DELETE FROM sys_menu WHERE menu_id BETWEEN 90660001 AND 90669999;

-- ---------- 顶级目录：生产管理 ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES (90660001, '生产管理', 0, 21, 'prod-manage', NULL, NULL, NULL, 1, 0, 'M', '0', '0', '', 'build', 'admin', NOW(), '合同78-81 生产管理目录');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES
(90660011, '客户档案管理', 90660001, 1, 'customer-archive', 'mk/customer/index', NULL, NULL, 1, 0, 'C', '0', '0', 'mk:customer:list', 'peoples', 'admin', NOW(), '复用销售管理客户档案'),
(90660012, '生产计划管理', 90660001, 2, 'prod-plan', 'mms/mps/index', NULL, NULL, 1, 0, 'C', '0', '0', 'mms:mps:list', 'plan', 'admin', NOW(), '复用主生产计划'),
(90660013, '生产订单管理', 90660001, 3, 'prod-order', 'mms/workorder/index', NULL, NULL, 1, 0, 'C', '0', '0', 'mms:workorder:list', 'form', 'admin', NOW(), '复用工单管理'),
(90660014, '进度追踪管理', 90660001, 4, 'progress-track', 'mms/finishAnalysis/index', NULL, NULL, 1, 0, 'C', '0', '0', 'mms:finishAnalysis:list', 'chart', 'admin', NOW(), '复用工单完工分析');

-- ---------- 顶级目录：车间执行 ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES (90660002, '车间执行', 0, 22, 'workshop-exec', NULL, NULL, NULL, 1, 0, 'M', '0', '0', '', 'component', 'admin', NOW(), '合同82-88 车间执行目录');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES
(90660021, '生产派工管理', 90660002, 1, 'prod-dispatch', 'mms/dispatch/index', NULL, NULL, 1, 0, 'C', '0', '0', 'mms:dispatch:list', 'people', 'admin', NOW(), '复用派工管理'),
(90660022, 'APS智能排产', 90660002, 2, 'aps-schedule', 'mms/schedule/gantt', NULL, NULL, 1, 0, 'C', '0', '0', 'mms:schedule:list', 'date', 'admin', NOW(), '复用分析排产甘特图'),
(90660023, '工序任务管理', 90660002, 3, 'process-task', 'food/wip/index', NULL, NULL, 1, 0, 'C', '0', '0', 'food:wip:list', 'monitor', 'admin', NOW(), '复用在制品台账(工序进度)'),
(90660024, '生产报工管理', 90660002, 4, 'prod-report', 'mms/report/index', NULL, NULL, 1, 0, 'C', '0', '0', 'mms:report:list', 'edit', 'admin', NOW(), '复用报工管理'),
(90660025, '车间物料管理', 90660002, 5, 'workshop-material', 'mms/issue/index', NULL, NULL, 1, 0, 'C', '0', '0', 'mms:issue:list', 'shopping', 'admin', NOW(), '复用领料管理'),
(90660026, '生产返工管理', 90660002, 6, 'prod-rework', 'mms/abnormal/index', NULL, NULL, 1, 0, 'C', '0', '0', 'mms:abnormal:list', 'bug', 'admin', NOW(), '复用异常管理(返工处置)'),
(90660027, '生产统计管理', 90660002, 7, 'prod-statistics', 'mms/dashboard/index', NULL, NULL, 1, 0, 'C', '0', '0', 'mms:dashboard:list', 'dashboard', 'admin', NOW(), '复用生产统计分析');

-- ---------- 授权：新菜单分配给所有系统角色（与既往验收做法一致） ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id
FROM sys_role r
CROSS JOIN sys_menu m
WHERE m.menu_id BETWEEN 90660001 AND 90669999
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id);
