-- =====================================================================
-- 采购模块审批开关初始化脚本
-- 功能：为采购模块 8 个审批流提供"是否启用审批"配置
--   开关启用(1) = 提交后进入待审批，需人工审批（默认，保持业务规范）
--   开关关闭(0) = 提交后系统自动审批通过（审批日志仍记录"系统自动审批"，可追溯）
-- 说明：开关只影响新提交的单据；切换时已处于"待审批"状态的单据仍走人工审批
-- 复用：sys_approval_switch 表与 ruoyi-mk 的 IMkApprovalSwitchService（含60秒缓存）
-- 依赖：sys_menu 中已存在 menu_id=4197 的"采购管理"目录
-- @date 2026-11-29
-- =====================================================================

-- 1. 种子数据（8 个审批流，开关表已由 approval_switch_init.sql 创建，此处仅 INSERT）
INSERT INTO `sys_approval_switch` (`switch_key`, `switch_name`, `switch_group`, `audit_enabled`, `effect_desc`, `order_num`, `create_time`, `remark`) VALUES
('pms_request_audit',          '采购申请审批',   '采购管理', '1', '采购申请提交后系统自动审批通过，可直接生成采购订单', 100, sysdate(), '采购申请审批'),
('pms_inquiry_audit',          '询比价审批',     '采购管理', '1', '询价单提交审核后系统自动审核通过，可直接录入报价并定标', 110, sysdate(), '询比价（询价单）审核'),
('pms_contract_audit',         '采购合同审批',   '采购管理', '1', '采购合同提交审核后系统自动审核生效', 120, sysdate(), '采购合同审批'),
('pms_contract_change_audit',  '采购合同变更审批', '采购管理', '1', '合同变更申请提交后自动审核通过并立即应用变更内容', 130, sysdate(), '采购合同变更申请审核'),
('pms_order_audit',            '采购订单审批',   '采购管理', '1', '采购订单提交后系统自动审批通过（直接转为已下单，并自动生成应付信息）', 140, sysdate(), '采购订单审批'),
('pms_receive_audit',          '收货验收审批',   '采购管理', '1', '收货单提交验收审核后系统自动审核通过，按验收结果确定最终状态', 150, sysdate(), '收货验收单审核'),
('pms_return_audit',           '退货审批',       '采购管理', '1', '退货单提交后系统自动审批通过，并自动生成退货出库单', 160, sysdate(), '采购退货单审批'),
('pms_invoice_audit',          '发票结算审批',   '采购管理', '1', '采购发票提交审核后系统自动审核通过，可继续登记付款', 170, sysdate(), '采购发票结算审批')
ON DUPLICATE KEY UPDATE `switch_name` = VALUES(`switch_name`), `switch_group` = VALUES(`switch_group`), `effect_desc` = VALUES(`effect_desc`), `order_num` = VALUES(`order_num`);

-- 2. 菜单：采购管理(4197)下新增"审批开关"页面（固定 menu_id 9064629，幂等）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064629, '审批开关', 4197, 90, 'approvalSwitch', 'pms/approvalSwitch/index', '', '', 1, 0, 'C', '0', '0', 'pms:switch:list', 'switch', 'admin', sysdate(), '采购业务审批开关配置（关闭后提交自动审批通过）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064629 OR perms = 'pms:switch:list');
SET @pmsSwitchMenuId = 9064629;

-- 3. 按钮权限：切换开关（固定 menu_id 9064630，幂等）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064630, '审批开关修改', @pmsSwitchMenuId, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'pms:switch:edit', '#', 'admin', sysdate(), '切换采购审批开/关'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064630 OR perms = 'pms:switch:edit');

-- 4. 授权：分配给超级管理员角色（role_id=1，RuoYi 超管默认可见，此处登记便于其他角色参照复制）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE (m.menu_id = @pmsSwitchMenuId OR m.parent_id = @pmsSwitchMenuId)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = m.menu_id);

-- 回滚脚本（如需撤销）：
-- DELETE FROM sys_role_menu WHERE menu_id IN (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE perms LIKE 'pms:switch:%') t);
-- DELETE FROM sys_menu WHERE perms LIKE 'pms:switch:%';
-- DELETE FROM sys_approval_switch WHERE switch_group = '采购管理';
