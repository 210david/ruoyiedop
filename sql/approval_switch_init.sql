-- =====================================================================
-- 业务审批开关初始化脚本
-- 功能：为营销/销售模块 8 个审批流提供"是否启用审批"配置
--   开关启用(1) = 提交后进入待审批，需人工审批（默认，保持业务规范）
--   开关关闭(0) = 提交后系统自动审批通过（审批日志仍记录"系统自动审批"，可追溯）
-- 说明：开关只影响新提交的单据；切换时已处于"待审批"状态的单据仍走人工审批
-- 依赖：sys_menu 中已存在 menu_id=4000 的"营销管理"目录
-- @date 2026-11-26
-- =====================================================================

-- 1. 审批开关表
CREATE TABLE IF NOT EXISTS `sys_approval_switch` (
  `switch_id`     bigint       NOT NULL AUTO_INCREMENT COMMENT '开关ID',
  `switch_key`    varchar(64)  NOT NULL                COMMENT '开关编码（业务代码引用，不可变更）',
  `switch_name`   varchar(64)  NOT NULL                COMMENT '开关名称',
  `switch_group`  varchar(32)  DEFAULT ''              COMMENT '业务分组（销售管理/合同管理/线索管理/返利管理/内容营销）',
  `audit_enabled` char(1)      DEFAULT '1'             COMMENT '审批开关（1启用审批 0关闭审批自动通过）',
  `effect_desc`   varchar(200) DEFAULT ''              COMMENT '关闭审批后的效果说明',
  `order_num`     int          DEFAULT 0               COMMENT '显示顺序',
  `create_by`     varchar(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`   datetime     DEFAULT NULL            COMMENT '创建时间',
  `update_by`     varchar(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`   datetime     DEFAULT NULL            COMMENT '更新时间',
  `remark`        varchar(500) DEFAULT ''              COMMENT '备注',
  PRIMARY KEY (`switch_id`),
  UNIQUE KEY `uk_switch_key` (`switch_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='业务审批开关表';

-- 2. 兼容升级：若表已存在但缺少 create_time 列则补齐（首次执行时表刚建好，会自动跳过）
SET @has_col = (SELECT COUNT(*) FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'sys_approval_switch' AND COLUMN_NAME = 'create_time');
SET @ddl = IF(@has_col = 0,
    'ALTER TABLE sys_approval_switch ADD COLUMN create_time datetime DEFAULT NULL COMMENT ''创建时间'' AFTER order_num',
    'SELECT ''create_time already exists''');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 3. 种子数据（8 个审批流）
INSERT INTO `sys_approval_switch` (`switch_key`, `switch_name`, `switch_group`, `audit_enabled`, `effect_desc`, `order_num`, `create_time`, `remark`) VALUES
('mk_order_audit',      '销售开单审批',   '销售管理', '1', '订单提交后系统自动审核通过（信用额度校验仍会执行），可直接安排发货', 10, sysdate(), '销售开单（销售订单）审批'),
('mk_sale_exchange',    '销售换货审批',   '销售管理', '1', '换货单提交后自动审批通过，可直接执行一键出入库', 20, sysdate(), '销售换货单审批'),
('mk_order_return',     '销售退货审批',   '销售管理', '1', '退货单提交后自动审批通过，可继续执行退货入库', 30, sysdate(), '销售退货单审批'),
('mk_contract_approve', '合同审批',       '合同管理', '1', '合同提交审批后自动审批生效', 40, sysdate(), '销售合同审批'),
('mk_contract_change',  '合同变更审批',   '合同管理', '1', '变更申请提交后自动审批通过并立即应用变更内容', 50, sysdate(), '合同变更申请审批'),
('mk_lead_pool_claim',  '线索公海领取审批', '线索管理', '1', '公海领取申请提交后自动通过，线索直接分配给申请人', 60, sysdate(), '公海线索领取申请审批'),
('mk_rebate_offset',    '返利冲抵审批',   '返利管理', '1', '冲抵登记后自动审核通过并更新结算单冲抵进度', 70, sysdate(), '返利冲抵（红票依据）审核'),
('mk_content_audit',    '内容审核',       '内容营销', '1', '营销内容提交后自动审核通过并发布', 80, sysdate(), '营销内容审核')
ON DUPLICATE KEY UPDATE `switch_name` = VALUES(`switch_name`), `switch_group` = VALUES(`switch_group`), `effect_desc` = VALUES(`effect_desc`), `order_num` = VALUES(`order_num`);

-- 3. 菜单：营销管理(4000)下新增"审批开关"页面（固定 menu_id 9064626，幂等）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064626, '审批开关', 4000, 90, 'approvalSwitch', 'mk/approvalSwitch/index', '', '', 1, 0, 'C', '0', '0', 'marketing:switch:list', 'switch', 'admin', sysdate(), '业务审批开关配置（关闭后提交自动审批通过）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064626 OR perms = 'marketing:switch:list');
SET @approvalSwitchMenuId = 9064626;

-- 4. 按钮权限：切换开关（固定 menu_id 9064627，幂等）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064627, '审批开关修改', @approvalSwitchMenuId, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:switch:edit', '#', 'admin', sysdate(), '切换审批开/关'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064627 OR perms = 'marketing:switch:edit');

-- 5. 授权：分配给超级管理员角色（role_id=1，RuoYi 超管默认可见，此处登记便于其他角色参照复制）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE (m.menu_id = @approvalSwitchMenuId OR m.parent_id = @approvalSwitchMenuId)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = m.menu_id);

-- 回滚脚本（如需撤销）：
-- DELETE FROM sys_role_menu WHERE menu_id IN (SELECT menu_id FROM (SELECT menu_id FROM sys_menu WHERE perms LIKE 'marketing:switch:%') t);
-- DELETE FROM sys_menu WHERE perms LIKE 'marketing:switch:%';
-- DROP TABLE IF EXISTS sys_approval_switch;
