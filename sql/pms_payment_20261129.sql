-- =============================================================
-- 采购付款管理模块（应付信息 + 实际付款登记）及菜单重构
-- 参考营销收款管理（mk_payment_plan / mk_payment_record）
-- 适用库：RUOYI_DWX   日期：2026-11-29
-- 功能说明：
--   1. 采购合同管理独立为一级菜单（原"合同和订单管理"目录移除）
--   2. 采购订单移入"采购订单执行"菜单，排第一位
--   3. 新增"付款管理"菜单（应付信息 + 实际付款登记，仿收款管理）
--   4. 原"供应商应付"更名"付款流水统计"（纯统计，去掉付款登记）
-- =============================================================

-- ----------------------------
-- 0. 自检环境（该库为滇味鲜 DWX，校验特征数据，防止误执行到其它库）
-- ----------------------------
-- 预期返回 ≥ 1
SELECT COUNT(*) AS check_dwx FROM sys_menu WHERE menu_id = 4197 AND menu_name = '采购管理';

-- ----------------------------
-- 1. 新表：采购应付信息（应付计划，仿 mk_payment_plan）
-- ----------------------------
CREATE TABLE IF NOT EXISTS `pms_payment_plan` (
  `plan_id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '应付ID',
  `contract_id`      BIGINT       DEFAULT NULL COMMENT '合同ID',
  `contract_no`      VARCHAR(64)  DEFAULT NULL COMMENT '合同编号',
  `order_id`         BIGINT       DEFAULT NULL COMMENT '采购订单ID',
  `order_no`         VARCHAR(64)  DEFAULT NULL COMMENT '采购订单编号',
  `supplier_id`      BIGINT       NOT NULL COMMENT '供应商ID',
  `period_no`        INT          NOT NULL DEFAULT 1 COMMENT '期次',
  `plan_amount`      DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT '应付金额',
  `plan_date`        DATE         DEFAULT NULL COMMENT '应付日期',
  `actual_amount`    DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT '已付金额',
  `actual_date`      DATE         DEFAULT NULL COMMENT '最近付款日期',
  `product_detail`   VARCHAR(1000) DEFAULT NULL COMMENT '商品明细',
  `payment_status`   CHAR(1)      NOT NULL DEFAULT '0' COMMENT '付款状态(0待付款 1已付款 2已逾期 3部分付款)',
  `payment_method`   VARCHAR(10)  DEFAULT NULL COMMENT '付款方式(0银行转账 1承兑汇票 2现金 3其他)',
  `bank_account`     VARCHAR(100) DEFAULT NULL COMMENT '银行账户',
  `pay_attachment`   VARCHAR(500) DEFAULT NULL COMMENT '付款凭证附件',
  `overdue_flag`     CHAR(1)      NOT NULL DEFAULT '0' COMMENT '是否逾期(0否 1是)',
  `source_type`      VARCHAR(20)  NOT NULL DEFAULT 'order' COMMENT '来源类型(order=采购订单)',
  `source_no`        VARCHAR(64)  DEFAULT NULL COMMENT '来源单据编号',
  `create_by`        VARCHAR(64)  DEFAULT '' COMMENT '创建者',
  `create_time`      DATETIME     DEFAULT NULL COMMENT '创建时间',
  `update_by`        VARCHAR(64)  DEFAULT '' COMMENT '更新者',
  `update_time`      DATETIME     DEFAULT NULL COMMENT '更新时间',
  `remark`           VARCHAR(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`plan_id`),
  KEY `idx_pp_order` (`order_id`),
  KEY `idx_pp_supplier` (`supplier_id`),
  KEY `idx_pp_status` (`payment_status`),
  KEY `idx_pp_date` (`plan_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购应付信息表';

-- ----------------------------
-- 2. 新表：实际付款登记（付款记录，仿 mk_payment_record）
-- ----------------------------
CREATE TABLE IF NOT EXISTS `pms_payment_record` (
  `record_id`        BIGINT       NOT NULL AUTO_INCREMENT COMMENT '付款记录ID',
  `plan_id`          BIGINT       NOT NULL COMMENT '应付ID',
  `order_id`         BIGINT       DEFAULT NULL COMMENT '采购订单ID',
  `order_no`         VARCHAR(64)  DEFAULT NULL COMMENT '采购订单编号',
  `supplier_id`      BIGINT       DEFAULT NULL COMMENT '供应商ID',
  `this_amount`      DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT '本次付款金额',
  `payment_method`   VARCHAR(10)  DEFAULT NULL COMMENT '付款方式(0银行转账 1承兑汇票 2现金 3其他)',
  `bank_account`     VARCHAR(100) DEFAULT NULL COMMENT '银行账户',
  `pay_attachment`   VARCHAR(500) DEFAULT NULL COMMENT '付款凭证附件',
  `payment_date`     DATE         NOT NULL COMMENT '付款日期',
  `confirm_status`   CHAR(1)      NOT NULL DEFAULT '0' COMMENT '确认状态(0待确认 1已确认 2已驳回)',
  `confirm_by`       VARCHAR(64)  DEFAULT NULL COMMENT '确认人',
  `confirm_time`     DATETIME     DEFAULT NULL COMMENT '确认时间',
  `create_by`        VARCHAR(64)  DEFAULT '' COMMENT '创建者',
  `create_time`      DATETIME     DEFAULT NULL COMMENT '创建时间',
  `update_by`        VARCHAR(64)  DEFAULT '' COMMENT '更新者',
  `update_time`      DATETIME     DEFAULT NULL COMMENT '更新时间',
  `remark`           VARCHAR(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`record_id`),
  KEY `idx_pr_plan` (`plan_id`),
  KEY `idx_pr_supplier` (`supplier_id`),
  KEY `idx_pr_confirm` (`confirm_status`),
  KEY `idx_pr_date` (`payment_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购实际付款登记表';

-- ----------------------------
-- 3. 字典：付款状态
-- ----------------------------
DELETE FROM sys_dict_data WHERE dict_type = 'pms_payment_status';
DELETE FROM sys_dict_type WHERE dict_type = 'pms_payment_status';
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
VALUES ('采购付款状态', 'pms_payment_status', '0', 'admin', NOW(), '采购付款管理-应付付款状态');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
VALUES
 (1, '待付款', '0', 'pms_payment_status', '', 'warning', 'N', '0', 'admin', NOW(), ''),
 (2, '已付款', '1', 'pms_payment_status', '', 'success', 'N', '0', 'admin', NOW(), ''),
 (3, '已逾期', '2', 'pms_payment_status', '', 'danger',  'N', '0', 'admin', NOW(), ''),
 (4, '部分付款', '3', 'pms_payment_status', '', 'primary', 'N', '0', 'admin', NOW(), '');

-- ----------------------------
-- 4. 菜单调整
-- ----------------------------
-- 4.1 采购合同管理独立为一级菜单（挂在采购管理下，替代原"合同和订单管理"目录位置）
UPDATE sys_menu SET menu_name = '采购合同管理', parent_id = 4197, order_num = 4, visible = '0'
WHERE menu_id = 4428 AND menu_name = '采购合同';

-- 4.2 采购订单移入"采购订单执行"，排第一位
UPDATE sys_menu SET parent_id = 4441, order_num = 1 WHERE menu_id = 4434 AND menu_name = '采购订单';

-- 4.3 "采购订单执行"下其余菜单重新排序
UPDATE sys_menu SET order_num = 2 WHERE menu_id = 4442 AND menu_name = '收货验收';
UPDATE sys_menu SET order_num = 3 WHERE menu_id = 4448 AND menu_name = '退货管理';
UPDATE sys_menu SET order_num = 4 WHERE menu_id = 4454 AND menu_name = '发票结算';

-- 4.4 原"供应商应付"更名"付款流水统计"，排最后（纯统计，无付款登记）
UPDATE sys_menu SET menu_name = '付款流水统计', order_num = 6 WHERE menu_id = 907140 AND menu_name = '供应商应付';
-- 删除其下的"付款登记"按钮权限
DELETE FROM sys_role_menu WHERE menu_id = 907141;
DELETE FROM sys_menu WHERE menu_id = 907141 AND perms = 'mk:supplierAp:pay';

-- 4.5 删除空目录"合同和订单管理"
DELETE FROM sys_role_menu WHERE menu_id = 4427;
DELETE FROM sys_menu WHERE menu_id = 4427 AND menu_name = '合同和订单管理';

-- ----------------------------
-- 5. 新增"付款管理"菜单（应付信息 + 实际付款登记，固定 menu_id，幂等）
-- ----------------------------
SELECT @pid := 4441; -- 采购订单执行

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907301, '付款管理', @pid, 5, 'payment', 'pms/payment/index', 1, 0, 'C', '0', '0', 'pms:payment:list', 'money', 'admin', NOW(), '采购付款管理（应付信息+实际付款登记）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907301 OR perms = 'pms:payment:list');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907302, '应付查询', 907301, 1, '#', '', 1, 0, 'F', '0', '0', 'pms:payment:query',   '#', 'admin', NOW(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907302)
UNION ALL SELECT 907303, '应付新增', 907301, 2, '#', '', 1, 0, 'F', '0', '0', 'pms:payment:add',     '#', 'admin', NOW(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907303)
UNION ALL SELECT 907304, '应付修改', 907301, 3, '#', '', 1, 0, 'F', '0', '0', 'pms:payment:edit',    '#', 'admin', NOW(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907304)
UNION ALL SELECT 907305, '应付删除', 907301, 4, '#', '', 1, 0, 'F', '0', '0', 'pms:payment:remove',  '#', 'admin', NOW(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907305)
UNION ALL SELECT 907306, '应付导出', 907301, 5, '#', '', 1, 0, 'F', '0', '0', 'pms:payment:export',  '#', 'admin', NOW(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907306)
UNION ALL SELECT 907307, '付款登记', 907301, 6, '#', '', 1, 0, 'F', '0', '0', 'pms:payment:record',  '#', 'admin', NOW(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907307)
UNION ALL SELECT 907308, '付款确认', 907301, 7, '#', '', 1, 0, 'F', '0', '0', 'pms:payment:confirm', '#', 'admin', NOW(), '' WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907308);

-- 5.2 授权：与"采购订单"现有授权角色保持一致
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON m.menu_id IN (907301, 907302, 907303, 907304, 907305, 907306, 907307, 907308)
WHERE rm.menu_id = 4434
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);

-- ----------------------------
-- 6. 自检段（执行后请人工核对以下结果）
-- ----------------------------
-- 6.1 应为 采购管理(4197) 下直接菜单：含"采购合同管理"
SELECT menu_id, menu_name, order_num, menu_type FROM sys_menu WHERE parent_id = 4197 ORDER BY order_num;

-- 6.2 应为 采购订单执行(4441) 下菜单：采购订单(1) 收货验收(2) 退货管理(3) 发票结算(4) 付款管理(5) 付款流水统计(6)
SELECT menu_id, menu_name, order_num, component FROM sys_menu WHERE parent_id = 4441 ORDER BY order_num;

-- 6.3 应无空目录 4427、无按钮 907141
SELECT COUNT(*) AS check_removed FROM sys_menu WHERE menu_id IN (4427, 907141);

-- 6.4 付款管理按钮应已授权
SELECT menu_id, menu_name, perms FROM sys_menu WHERE parent_id = 907301 ORDER BY order_num;
