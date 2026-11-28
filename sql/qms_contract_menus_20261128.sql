-- ============================================================
-- 合同验收：质量管理(4727)下新增合同同名菜单入口
-- 复用QMS现有页面（仅新增菜单入口，不新增代码）
-- 合同 91-94 质量管理：工序质检任务管理/工序质检结果管理/派工质检任务管理/委外质检结果管理
-- （合同 88 生产统计管理已由 prod_contract_menus_20261128.sql 在车间执行下覆盖）
-- （合同 89 质检项管理：将现有「检验标准库」4729 直接改名，不重复新增菜单）
-- （合同 90 工艺质检方案管理：将现有「抽样方案」4926 直接改名，不重复新增菜单）
-- （合同 95 质检追溯管理：系统已有「质量追溯」4833 完整覆盖，不重复新增）
-- ============================================================

-- 幂等清理
DELETE FROM sys_role_menu WHERE menu_id BETWEEN 90670001 AND 90679999;
DELETE FROM sys_menu WHERE menu_id BETWEEN 90670001 AND 90679999;

-- ---------- 合同89：检验标准库改名为质检项管理（path/component/perms 不变） ----------
UPDATE sys_menu
SET menu_name = '质检项管理'
WHERE menu_id = 4729
  AND menu_name = '检验标准库';

-- ---------- 合同90：抽样方案改名为工艺质检方案管理（path/component/perms 不变） ----------
UPDATE sys_menu
SET menu_name = '工艺质检方案管理'
WHERE menu_id = 4926
  AND menu_name = '抽样方案';

-- ---------- 合同同名菜单（挂质量管理 4727 下，order 30+ 避让现有菜单） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES
-- 合同91 工序质检任务管理：复用检验任务，路由预置检验类型IPQC（过程检验）
(90670013, '工序质检任务管理', 4727, 32, 'process-qc-task', 'qms/task/index', '{"inspType":"IPQC"}', NULL, 1, 0, 'C', '0', '0', 'qms:task:list', 'monitor', 'admin', NOW(), '合同91 复用检验任务(IPQC过程检验)'),
-- 合同92 工序质检结果管理：复用质量数据报表
(90670014, '工序质检结果管理', 4727, 33, 'process-qc-result', 'qms/report/index', NULL, NULL, 1, 0, 'C', '0', '0', 'qms:report:list', 'chart', 'admin', NOW(), '合同92 复用质量数据报表'),
-- 合同93 派工质检任务管理：复用检验任务（手动创建派工质检）
(90670015, '派工质检任务管理', 4727, 34, 'dispatch-qc-task', 'qms/task/index', NULL, NULL, 1, 0, 'C', '0', '0', 'qms:task:list', 'edit', 'admin', NOW(), '合同93 复用检验任务'),
-- 合同94 委外质检结果管理：复用检验任务，路由预置检验类型IQC（来料/委外回厂检验）
(90670016, '委外质检结果管理', 4727, 35, 'outsource-qc-result', 'qms/task/index', '{"inspType":"IQC"}', NULL, 1, 0, 'C', '0', '0', 'qms:task:list', 'shopping', 'admin', NOW(), '合同94 复用检验任务(IQC来料检验)');

-- ---------- 授权：新菜单分配给所有系统角色（与既往验收做法一致） ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id
FROM sys_role r
CROSS JOIN sys_menu m
WHERE m.menu_id BETWEEN 90670001 AND 90679999
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id);

-- ---------- 校验 ----------
SELECT menu_id, menu_name, parent_id, order_num, path, component, query, perms
FROM sys_menu WHERE menu_id BETWEEN 90670001 AND 90679999 ORDER BY order_num;
SELECT COUNT(*) AS role_menu_cnt FROM sys_role_menu WHERE menu_id BETWEEN 90670001 AND 90679999;
