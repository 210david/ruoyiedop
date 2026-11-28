-- ============================================================
-- 财务模块 · 预算管理（轻量版）
-- 工程：RuoYi-Vue3
--
-- 【范围】合同清单第 5 项财务管理「预算管理」补建：
--   · 预算录入：按 会计期间 + 会计科目 维度登记预算金额
--   · 执行查询：执行数由 fin_voucher_entry（已审核/已记账凭证借方）
--     按科目编码前缀（含下级科目）+ 期间实时汇总，不落库
--   不含部门/项目维度、审批流与超额预警（轻量版约定）
--
-- 【零侵入】不修改既有表与菜单，仅新增 fin_budget 表 + 预算菜单
-- 【幂等】全部 IF NOT EXISTS / WHERE NOT EXISTS，可重复执行
--
-- 执行：mysql -uroot -p -D ry-vue < sql/fin/fin_15_budget.sql
-- ============================================================

SET NAMES utf8mb4;

-- ------------------------------------------------------------
-- 一、预算表
--   执行数不落库：fin_voucher_entry 上已有 idx_subject_period
--   (account_code, period) 索引，实时汇总即可，避免执行数与凭证
--   不同步的维护负担。
--   【删除策略】预算为计划型配置数据，无任何表引用本表，
--   采用物理删除 + (period, subject_code) 真唯一索引，
--   数据库层面强制「同期间同科目仅一条预算」，
--   规避软删占位导致的唯一索引失效问题。
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS fin_budget (
    budget_id      BIGINT        NOT NULL AUTO_INCREMENT COMMENT '预算ID',
    company_id     BIGINT        DEFAULT 0               COMMENT '预留账套ID',
    period         VARCHAR(6)    NOT NULL                COMMENT '会计期间 YYYYMM',
    subject_code   VARCHAR(20)   NOT NULL                COMMENT '会计科目编码（fin_subject.subject_code）',
    subject_name   VARCHAR(100)  DEFAULT NULL            COMMENT '科目名称（冗余，展示用）',
    budget_amount  DECIMAL(14,2) NOT NULL                COMMENT '预算金额',
    create_by      VARCHAR(64)   DEFAULT ''              COMMENT '创建者',
    create_time    DATETIME      DEFAULT NULL            COMMENT '创建时间',
    update_by      VARCHAR(64)   DEFAULT ''              COMMENT '更新者',
    update_time    DATETIME      DEFAULT NULL            COMMENT '更新时间',
    remark         VARCHAR(500)  DEFAULT NULL            COMMENT '备注',
    PRIMARY KEY (`budget_id`),
    UNIQUE KEY `uk_period_subject` (`period`, `subject_code`),
    KEY `idx_period` (`period`),
    CONSTRAINT `chk_budget_amount` CHECK (`budget_amount` > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='财务预算表（轻量版：期间+科目维度）';

-- ------------------------------------------------------------
-- 二、菜单（挂在 财务管理 目录下，order_num=10，排在财务配置前）
-- ------------------------------------------------------------
SET @finDirId := (SELECT menu_id FROM sys_menu
                  WHERE menu_name = '财务管理' AND parent_id = 0 LIMIT 1);

INSERT INTO sys_menu (
  menu_name, parent_id, order_num, path, component, route_name,
  is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark
)
SELECT '预算管理', @finDirId, '10', 'budget', 'fin/budget/index', 'FinBudget',
       1, 0, 'C', '0', '0', 'fin:budget:list', 'money', 'admin', sysdate(),
       '预算管理（期间+科目维度，执行数取自总账凭证）'
WHERE @finDirId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE route_name = 'FinBudget');

SET @finBudgetId := (SELECT menu_id FROM sys_menu WHERE route_name = 'FinBudget' LIMIT 1);

-- 按钮权限
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '预算查询', @finBudgetId, 1, '', 'F', '0', '0', 'fin:budget:query', 'admin', sysdate()
WHERE @finBudgetId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'fin:budget:query' AND menu_type = 'F');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '预算新增', @finBudgetId, 2, '', 'F', '0', '0', 'fin:budget:add', 'admin', sysdate()
WHERE @finBudgetId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'fin:budget:add' AND menu_type = 'F');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '预算修改', @finBudgetId, 3, '', 'F', '0', '0', 'fin:budget:edit', 'admin', sysdate()
WHERE @finBudgetId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'fin:budget:edit' AND menu_type = 'F');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '预算删除', @finBudgetId, 4, '', 'F', '0', '0', 'fin:budget:remove', 'admin', sysdate()
WHERE @finBudgetId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'fin:budget:remove' AND menu_type = 'F');

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '预算导出', @finBudgetId, 5, '', 'F', '0', '0', 'fin:budget:export', 'admin', sysdate()
WHERE @finBudgetId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'fin:budget:export' AND menu_type = 'F');

-- ------------------------------------------------------------
-- 三、角色授权（沿用 fin_03 职责分离口径）
--   财务经理：全部（预算属财务管控动作）
--   会计：查询/新增/修改/导出（编制预算是会计日常）
--   出纳：不给（钱账分离，预算不是出纳职责）
-- ------------------------------------------------------------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id
FROM sys_role r, sys_menu m
WHERE r.role_key IN ('fin_manager', 'fin_accountant')
  AND m.route_name = 'FinBudget'
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id
  );

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id
FROM sys_role r, sys_menu m
WHERE r.role_key IN ('fin_manager', 'fin_accountant')
  AND m.perms IN ('fin:budget:query', 'fin:budget:add', 'fin:budget:edit', 'fin:budget:remove', 'fin:budget:export')
  AND (
        (r.role_key = 'fin_manager')
     OR (r.role_key = 'fin_accountant' AND m.perms <> 'fin:budget:remove')
      )
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = m.menu_id
  );
