-- =====================================================================
-- 财务模块菜单对齐合同功能清单（合同42-53项）  2026-11-28
-- 合同功能：总账管理/现金银行/收款管理/付款管理/销售退款/采购退款/
--           发票管理/成本管理/工资管理/费用管理/预算管理/固定资产
-- 处理：
--   1) 已有菜单改名并平铺到 财务管理 一级目录下（一眼可对应合同）
--   2) 新增 销售退款/采购退款/发票管理/工资管理 菜单（指向既有功能页面）
--   3) 新增 预算管理 菜单（代码已存在，补建 fin_budget 表）
--   4) 新增 费用管理 菜单（配套 fin_expense 表与前后端代码）
--   5) 期末结账/进项税抵扣/存货跌价准备 归入「期末处理」目录
--   6) 新增菜单权限分配给所有角色
-- =====================================================================

USE RUOYI_YDDF;

-- ---------------------------------------------------------------------
-- 0. 幂等保护：若已执行过则直接退出（通过检查预算菜单是否存在）
-- ---------------------------------------------------------------------
-- 本脚本整体可重复执行：INSERT 用 NOT EXISTS 防重，UPDATE 天然幂等。

-- ---------------------------------------------------------------------
-- 1. 已有菜单改名 + 挂到财务管理一级（parent 905938）
-- ---------------------------------------------------------------------
UPDATE sys_menu SET menu_name = '总账管理', parent_id = 905938, order_num = 1
 WHERE menu_id = 905987;                 -- 原：日常核算/总账凭证 fin/gl

UPDATE sys_menu SET menu_name = '现金银行', parent_id = 905938, order_num = 2
 WHERE menu_id = 905979;                 -- 原：资金管理（资金账户/资金流水）

UPDATE sys_menu SET menu_name = '收款管理', parent_id = 905938, order_num = 3
 WHERE menu_id = 905969;                 -- 原：日常核算/应收管理 fin/ar（含收款登记/核销）

UPDATE sys_menu SET menu_name = '付款管理', parent_id = 905938, order_num = 4
 WHERE menu_id = 905960;                 -- 原：日常核算/应付管理 fin/ap（含付款登记/核销）

UPDATE sys_menu SET menu_name = '成本管理', parent_id = 905938, order_num = 8
 WHERE menu_id = 905953;                 -- 原：日常核算/成本台账 fin/cost

UPDATE sys_menu SET menu_name = '固定资产', parent_id = 905938, order_num = 12
 WHERE menu_id = 906155;                 -- 原：日常核算/固定资产管理 fin/asset

UPDATE sys_menu SET parent_id = 905938, order_num = 13 WHERE menu_id = 906100;  -- 基础设置
UPDATE sys_menu SET parent_id = 905938, order_num = 14 WHERE menu_id = 905998;  -- 财务报表
UPDATE sys_menu SET parent_id = 905938, order_num = 16 WHERE menu_id = 906134;  -- 编码规则

-- ---------------------------------------------------------------------
-- 2. 新增目录与菜单（ID 90730000+，先防重）
-- ---------------------------------------------------------------------

-- 2.1 销售退款 → 复用销售管理订单退货页面
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730000, '销售退款', 905938, 5, 'salesRefund', 'mk/returnOrder/index', 'C', '0', '0', '', 'swap', 'admin', NOW(), '合同46：销售退款（复用销售管理-订单退货）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730000);

-- 2.2 采购退款 → 复用采购管理退货管理页面
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730001, '采购退款', 905938, 6, 'purchaseRefund', 'pms/return/index', 'C', '0', '0', '', 'shopping', 'admin', NOW(), '合同47：采购退款（复用采购管理-退货管理）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730001);

-- 2.3 发票管理目录（销售发票 + 采购发票）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730002, '发票管理', 905938, 7, 'invoiceMgr', NULL, 'M', '0', '0', '', 'documentation', 'admin', NOW(), '合同48：发票管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730002);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730003, '销售发票', 90730002, 1, 'sales', 'mk/invoice/index', 'C', '0', '0', '', '#', 'admin', NOW(), '复用销售管理-发票管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730003);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730004, '采购发票', 90730002, 2, 'purchase', 'pms/invoice/index', 'C', '0', '0', '', '#', 'admin', NOW(), '复用采购管理-发票结算'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730004);

-- 2.4 工资管理目录（复用人力资源薪资页面）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730005, '工资管理', 905938, 9, 'wage', NULL, 'M', '0', '0', '', 'money', 'admin', NOW(), '合同50：工资管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730005);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730006, '定薪调薪', 90730005, 1, 'salaryPlan', 'hr/salaryPlan/index', 'C', '0', '0', '', '#', 'admin', NOW(), '复用人力资源-定薪调薪'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730006);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730007, '计件方案', 90730005, 2, 'pieceworkPlan', 'hr/pieceworkPlan/index', 'C', '0', '0', '', '#', 'admin', NOW(), '复用人力资源-计件方案'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730007);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730008, '计件报工', 90730005, 3, 'jjbg', 'hr/pieceworkRecord/index', 'C', '0', '0', '', '#', 'admin', NOW(), '复用人力资源-计件报工'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730008);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730009, '薪资项字典', 90730005, 4, 'salaryItem', 'hr/salaryItem/index', 'C', '0', '0', '', '#', 'admin', NOW(), '复用人力资源-薪资项字典'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730009);

-- 2.5 费用管理（配套 fin_expense 表与前后端代码）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730010, '费用管理', 905938, 10, 'expense', 'fin/expense/index', 'C', '0', '0', 'fin:expense:list', 'form', 'admin', NOW(), '合同51：费用管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730010);

-- 费用管理按钮
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730011, '费用查询', 90730010, 1, '#', NULL, 'F', '0', '0', 'fin:expense:query', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730011);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730012, '费用新增', 90730010, 2, '#', NULL, 'F', '0', '0', 'fin:expense:add', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730012);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730013, '费用修改', 90730010, 3, '#', NULL, 'F', '0', '0', 'fin:expense:edit', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730013);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730014, '费用删除', 90730010, 4, '#', NULL, 'F', '0', '0', 'fin:expense:remove', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730014);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730015, '费用导出', 90730010, 5, '#', NULL, 'F', '0', '0', 'fin:expense:export', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730015);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730016, '费用审核', 90730010, 6, '#', NULL, 'F', '0', '0', 'fin:expense:audit', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730016);

-- 2.6 预算管理（页面与后端已存在，仅补菜单 + 表）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730017, '预算管理', 905938, 11, 'budget', 'fin/budget/index', 'C', '0', '0', 'fin:budget:list', 'chart', 'admin', NOW(), '合同52：预算管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730017);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730018, '预算查询', 90730017, 1, '#', NULL, 'F', '0', '0', 'fin:budget:query', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730018);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730019, '预算新增', 90730017, 2, '#', NULL, 'F', '0', '0', 'fin:budget:add', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730019);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730020, '预算修改', 90730017, 3, '#', NULL, 'F', '0', '0', 'fin:budget:edit', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730020);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730021, '预算删除', 90730017, 4, '#', NULL, 'F', '0', '0', 'fin:budget:remove', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730021);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 90730022, '预算导出', 90730017, 5, '#', NULL, 'F', '0', '0', 'fin:budget:export', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730022);

-- 2.7 期末处理目录：归拢 期末结账/进项税抵扣/存货跌价准备
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730023, '期末处理', 905938, 15, 'periodEnd', NULL, 'M', '0', '0', '', 'time', 'admin', NOW(), '期末结账/税务/跌价准备归集'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730023);

UPDATE sys_menu SET parent_id = 90730023, order_num = 1 WHERE menu_id = 906007;  -- 期末结账
UPDATE sys_menu SET parent_id = 90730023, order_num = 2 WHERE menu_id = 906012;  -- 进项税抵扣
UPDATE sys_menu SET parent_id = 90730023, order_num = 3 WHERE menu_id = 906013;  -- 存货跌价准备

-- ---------------------------------------------------------------------
-- 3. 清理空目录「日常核算」
-- ---------------------------------------------------------------------
DELETE FROM sys_role_menu WHERE menu_id = 906101;
DELETE FROM sys_menu WHERE menu_id = 906101 AND menu_type = 'M';

-- ---------------------------------------------------------------------
-- 4. 补建 fin_budget 预算表（页面/后端已存在，此前缺表）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS fin_budget (
  budget_id      BIGINT       NOT NULL AUTO_INCREMENT COMMENT '预算ID',
  company_id     BIGINT       NULL COMMENT '账套ID（预留）',
  period         VARCHAR(10)  NOT NULL COMMENT '会计期间 YYYYMM',
  subject_code   VARCHAR(64)  NOT NULL COMMENT '科目编码',
  subject_name   VARCHAR(200) NULL COMMENT '科目名称（冗余）',
  budget_amount  DECIMAL(18,2) NOT NULL DEFAULT 0 COMMENT '预算金额',
  del_flag       CHAR(1)      NOT NULL DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  create_by      VARCHAR(64)  NULL COMMENT '创建者',
  create_time    DATETIME     NULL COMMENT '创建时间',
  update_by      VARCHAR(64)  NULL COMMENT '更新者',
  update_time    DATETIME     NULL COMMENT '更新时间',
  remark         VARCHAR(500) NULL COMMENT '备注',
  PRIMARY KEY (budget_id),
  KEY idx_budget_period (period),
  KEY idx_budget_subject (subject_code)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '财务预算表';

-- ---------------------------------------------------------------------
-- 5. 新建 fin_expense 费用管理表
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS fin_expense (
  expense_id    BIGINT        NOT NULL AUTO_INCREMENT COMMENT '费用单ID',
  expense_no    VARCHAR(64)   NOT NULL COMMENT '单据编号',
  expense_type  VARCHAR(30)   NOT NULL COMMENT '费用类型（差旅费/办公费/业务招待费/交通费/通讯费/培训费/其他）',
  title         VARCHAR(200)  NULL COMMENT '费用摘要',
  amount        DECIMAL(18,2) NOT NULL DEFAULT 0 COMMENT '费用金额',
  expense_date  DATE          NOT NULL COMMENT '费用日期',
  period        VARCHAR(10)   NULL COMMENT '会计期间 YYYYMM（按费用日期归集）',
  status        CHAR(1)       NOT NULL DEFAULT '0' COMMENT '状态（0草稿 1已审核 2已作废）',
  audit_by      VARCHAR(64)   NULL COMMENT '审核人',
  audit_time    DATETIME      NULL COMMENT '审核时间',
  audit_remark  VARCHAR(500)  NULL COMMENT '审核意见',
  del_flag      CHAR(1)       NOT NULL DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  create_by     VARCHAR(64)   NULL COMMENT '创建者',
  create_time   DATETIME      NULL COMMENT '创建时间',
  update_by     VARCHAR(64)   NULL COMMENT '更新者',
  update_time   DATETIME      NULL COMMENT '更新时间',
  remark        VARCHAR(500)  NULL COMMENT '备注',
  PRIMARY KEY (expense_id),
  KEY idx_expense_period (period),
  KEY idx_expense_type (expense_type),
  KEY idx_expense_status (status)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '费用管理表';

-- ---------------------------------------------------------------------
-- 6. 新增菜单权限分配给所有角色（沿用既有惯例）
-- ---------------------------------------------------------------------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id
FROM sys_role r
JOIN sys_menu m ON m.menu_id IN (
  90730000, 90730001, 90730002, 90730003, 90730004,
  90730005, 90730006, 90730007, 90730008, 90730009,
  90730010, 90730011, 90730012, 90730013, 90730014, 90730015, 90730016,
  90730017, 90730018, 90730019, 90730020, 90730021, 90730022,
  90730023
)
WHERE r.del_flag = '0'
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id);

-- ---------------------------------------------------------------------
-- 7. 校验
-- ---------------------------------------------------------------------
-- 预期：财务管理下一级共 15 项（合同12项 + 基础设置/期末处理/编码规则/财务报表）
SELECT menu_id, menu_name, path, component, order_num, visible, status
FROM sys_menu WHERE parent_id = 905938 AND menu_type IN ('M','C') ORDER BY order_num;

-- =====================================================================
-- 2026-11-28 二次调整（按用户要求）
--   1) 基础设置排第一，财务报表排最后
--   2) 销售退款/采购退款归入「退款管理」目录
--   3) 销售发票/采购发票补充图标
-- =====================================================================

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90730030, '退款管理', 905938, 6, 'refund', NULL, 'M', '0', '0', '', 'swap', 'admin', NOW(), '销售退款/采购退款归集'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90730030);

UPDATE sys_menu SET parent_id = 90730030, order_num = 1 WHERE menu_id = 90730000;  -- 销售退款
UPDATE sys_menu SET parent_id = 90730030, order_num = 2 WHERE menu_id = 90730001;  -- 采购退款
UPDATE sys_menu SET icon = 'form'     WHERE menu_id = 90730003;                    -- 销售发票
UPDATE sys_menu SET icon = 'shopping' WHERE menu_id = 90730004;                    -- 采购发票

UPDATE sys_menu SET order_num = 1  WHERE menu_id = 906100;    -- 基础设置
UPDATE sys_menu SET order_num = 2  WHERE menu_id = 905987;    -- 总账管理
UPDATE sys_menu SET order_num = 3  WHERE menu_id = 905979;    -- 现金银行
UPDATE sys_menu SET order_num = 4  WHERE menu_id = 905969;    -- 收款管理
UPDATE sys_menu SET order_num = 5  WHERE menu_id = 905960;    -- 付款管理
UPDATE sys_menu SET order_num = 7  WHERE menu_id = 90730002;  -- 发票管理
UPDATE sys_menu SET order_num = 8  WHERE menu_id = 905953;    -- 成本管理
UPDATE sys_menu SET order_num = 9  WHERE menu_id = 90730005;  -- 工资管理
UPDATE sys_menu SET order_num = 10 WHERE menu_id = 90730010;  -- 费用管理
UPDATE sys_menu SET order_num = 11 WHERE menu_id = 90730024;  -- 预算管理
UPDATE sys_menu SET order_num = 12 WHERE menu_id = 906155;    -- 固定资产
UPDATE sys_menu SET order_num = 13 WHERE menu_id = 90730023;  -- 期末处理
UPDATE sys_menu SET order_num = 14 WHERE menu_id = 906134;    -- 编码规则
UPDATE sys_menu SET order_num = 15 WHERE menu_id = 905998;    -- 财务报表（最后）

INSERT IGNORE INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id FROM sys_role r JOIN sys_menu m ON m.menu_id IN (90730030, 90730000, 90730001)
WHERE r.del_flag = '0';
