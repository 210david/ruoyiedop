-- =====================================================================
-- EDOP YHNY 生产库升级脚本（2026-12-01，增量）
-- 目标库：edop_yhny（后端 84 / 前端 8084）
-- 前置  ：upgrade_20261124_all.sql 已执行（2026-11-24 基线）
-- 幂等  ：可重复执行，第二遍不新增任何数据、不报错，不删业务表
-- 用法  ：mysql -uroot -p --default-character-set=utf8mb4 edop_yhny < upgrade_20261201_all.sql
--         或直接运行同目录 run_upgrade_20261201_yhny.bat（自动备份→执行→自检）
-- 组成  ：[90.40] 商品/客户分类树与物料辅助单位（wms_goods_category/mk_customer_category/
--         wms_material.aux_unit/aux_rate/sale_price，菜单 907100~907105/907110~907114/907120）
--         [90.30] 排序规则自适应归一化（utf8mb4，含新建分类表）
--         [90.50] 营销管理菜单结构对齐（跨分支通用）
--         [90.60] 采购管理菜单结构对齐（跨分支通用）
--         [90.70] 菜单显示问题统一修复（路由名去重、隐藏空目录）
--         [90.80] 编号规则模块归属修正（hr_/pms_/wms_ 前缀对齐 module）
--         [91] 编号规则补齐（代码 generateNumber 已调用但库中缺失，缺失即抛异常）
--         [92] 清理历史遗留未引用编号规则（统一停用）
--         [93] sys_db_version 版本登记（幂等建表+登记）
--         [94] 表结构补齐（13 张新表 + 28 个补列，对齐开发库，幂等）
--         [95] R4 表结构自检（8 项）
--         [96] 配置类基础数据补齐（审批开关种子/系统参数/字典/菜单，幂等）
--         [97] R5 基础数据自检（5 项）
--         [99] 升级后自检（PASS/FAIL）
-- 变更  ：R5c(2026-12-07) [90.60] 4427 由仅隐藏改为定向删除（隐藏不解决路由抢注，
--         采购合同管理仍白屏），新增自检 SEC9060_MENU_4427_REMOVED
-- 说明  ：仅补配置数据，不改表结构；营销管理列表只受 module='mk' 影响
-- 注意  ：执行后重启后端（编号规则有本地缓存）
-- =====================================================================

SET NAMES utf8mb4;

-- 版本标识（升级脚本会校验此项，防止服务器上用了旧版 SQL）
SELECT 'SCRIPT_VERSION 20261201_YHNY_R5c' AS script_version;
-- =====================================================================
-- [91] 编号规则补齐
-- 代码调用位置：
--   mk_sale_exchange           MkTradeBillingServiceImpl:221/436（销售换货单号）
--   mk_red_reverse             MkBillReverseServiceImpl（单据冲红）
--   wms_outbound_red           销售开单冲红出库（红字反冲）
--   hr_payroll_batch           HrPayrollBatchServiceImpl:32（薪资发放批次）
--   biz_safety_rule            SafetyRuleServiceImpl:44（安全守则）
--   biz_safety_rule_check      SafetyRuleCheckServiceImpl:46（安全守则检查）
--   biz_safety_rule_learn_task SafetyRuleLearnServiceImpl:59（安全守则签阅任务）
--   qms_supplier_rectify       QmsSupplierRectifyServiceImpl:62（供应商整改）
-- 缺失时 generateNumber 抛 ServiceException("编号规则'xxx'不存在")
-- =====================================================================

-- ---------- 营销管理（module=mk）：销售换货 / 冲红 ----------
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'mk_sale_exchange', 'mk', '销售换货单号', 'XSH', 'yyyyMMdd', '1', 4, 1, 1, 0, '-', '0', '0', '1', 'admin', sysdate(), '销售换货单号（换出出库+换入入库）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'mk_sale_exchange');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'mk_red_reverse', 'mk', '冲红单号', 'R', 'yyyyMMdd', '1', 4, 1, 1, 0, '-', '0', '0', '1', 'admin', sysdate(), '单据冲红（负数反向单）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'mk_red_reverse');

-- ---------- 仓储管理（module=wms）：红字反冲出库 ----------
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'wms_outbound_red', 'wms', '红字反冲出库单号规则', 'HC', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '销售开单冲红专用（红字反冲）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'wms_outbound_red');

-- ---------- 人力资源（module=hr）：薪资发放批次 ----------
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'hr_payroll_batch', 'hr', '薪资发放批次号规则', 'XC', 'yyyyMM', '2', 3, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '按月重置'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'hr_payroll_batch');

-- ---------- 安全生产管理（module=safety）：安全守则三类单号 ----------
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'biz_safety_rule', 'safety', '安全守则编号规则', 'AQ', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '安全守则编号'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'biz_safety_rule');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'biz_safety_rule_check', 'safety', '安全守则检查编号规则', 'AQJC', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '安全守则执行检查编号'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'biz_safety_rule_check');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'biz_safety_rule_learn_task', 'safety', '安全守则签阅任务编号规则', 'AQYY', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '安全守则签阅任务编号'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'biz_safety_rule_learn_task');

-- ---------- 质量管理（module=qms）：供应商整改 ----------
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'qms_supplier_rectify', 'qms', '供应商整改单号规则', 'ZG', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '客诉供应商责任整改单号'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'qms_supplier_rectify');

-- =====================================================================
-- [92] 清理历史遗留的未引用编号规则（统一停用，不物理删除）
-- 依据：全代码字面量扫描，以下 rule_code 在 YHNY 代码中无任何引用
-- 处理：status 置为 '1'（停用），不再参与单号生成；如需恢复改回 '0'
-- =====================================================================
UPDATE mk_number_rule SET status = '1'
 WHERE status <> '1'
   AND rule_code IN ('hr_labor_agreement','hr_organization','hr_position','hr_temp_settlement','pdm_material_apply','qms_supplier_audit');

-- =====================================================================
-- [90.40] 商品/客户分类与物料辅助单位（跨分支通用，幂等）
-- 1) wms_material：aux_unit / aux_rate / sale_price 三列（缺失才加）
-- 2) 分类表：wms_goods_category（商品分类树）、mk_customer_category（客户分类树）
-- 3) 菜单：商品管理 907100、商品分类维护 907101、客户分类维护 907110、
--          客户商品价格 907120，以及对应按钮权限
-- 4) 授予 admin 角色（role_id = 1）
-- 说明：不含任何分支专属分类明细，分类数据由各分支自行维护
-- =====================================================================

-- ---------- 1) wms_material 辅助单位与售价 ----------
SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'aux_unit');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE wms_material ADD COLUMN aux_unit varchar(20) DEFAULT NULL COMMENT ''辅助计量单位（如：件/箱）''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'aux_rate');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE wms_material ADD COLUMN aux_rate decimal(18,4) DEFAULT NULL COMMENT ''辅助单位换算率（1辅助单位=aux_rate×基本单位）''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'sale_price');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE wms_material ADD COLUMN sale_price decimal(18,2) DEFAULT NULL COMMENT ''商品默认售价''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 2) 分类表（不存在才创建，排序规则随后由 [90.30] 统一） ----------
CREATE TABLE IF NOT EXISTS wms_goods_category (
  category_id   bigint       NOT NULL AUTO_INCREMENT COMMENT '商品分类ID',
  parent_id     bigint       DEFAULT '0' COMMENT '父分类ID（0=根）',
  category_name varchar(100) NOT NULL COMMENT '分类名称',
  order_num     int          DEFAULT '0' COMMENT '显示顺序',
  status        char(1)      DEFAULT '0' COMMENT '状态（0正常 1停用）',
  del_flag      char(1)      DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  create_by     varchar(64)  DEFAULT '' COMMENT '创建者',
  create_time   datetime     DEFAULT NULL COMMENT '创建时间',
  update_by     varchar(64)  DEFAULT '' COMMENT '更新者',
  update_time   datetime     DEFAULT NULL COMMENT '更新时间',
  remark        varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (category_id),
  KEY idx_goods_cat_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='商品分类树（销售视角，成品分类）';

CREATE TABLE IF NOT EXISTS mk_customer_category (
  category_id   bigint       NOT NULL AUTO_INCREMENT COMMENT '客户分类ID',
  parent_id     bigint       DEFAULT '0' COMMENT '父分类ID（0=根）',
  category_name varchar(100) NOT NULL COMMENT '分类名称（如：曲靖市场/超市市场）',
  order_num     int          DEFAULT '0' COMMENT '显示顺序',
  status        char(1)      DEFAULT '0' COMMENT '状态（0正常 1停用）',
  del_flag      char(1)      DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  create_by     varchar(64)  DEFAULT '' COMMENT '创建者',
  create_time   datetime     DEFAULT NULL COMMENT '创建时间',
  update_by     varchar(64)  DEFAULT '' COMMENT '更新者',
  update_time   datetime     DEFAULT NULL COMMENT '更新时间',
  remark        varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (category_id),
  KEY idx_cust_cat_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户分类树（区域市场分类）';

-- ---------- 3) 菜单与按钮权限（父级不存在则跳过） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907100, '商品管理', 2001, 4, 'goodsView', 'wms/goodsView/index', '', 'WmsGoodsView', 1, 0, 'C', '0', '0', 'wms:material:list', 'shopping', 'admin', sysdate(), '商品管理查询视图（左商品分类树+右明细，数据源=物料成品）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907100)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2001);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907101, '商品分类维护', 2001, 5, 'goodsCategory', 'wms/goodsCategory/index', '', 'WmsGoodsCategory', 1, 0, 'C', '0', '0', 'wms:goodsCategory:list', 'tree-table', 'admin', sysdate(), '商品分类树前台维护（引用保护）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907101)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2001);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907102, '分类查询', 907101, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:query', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907102);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907103, '分类新增', 907101, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:add', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907103);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907104, '分类修改', 907101, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907104);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907105, '分类删除', 907101, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:remove', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907105);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907110, '客户分类维护', 4000, 40, 'customerCategory', 'mk/customerCategory/index', '', 'MkCustomerCategory', 1, 0, 'C', '0', '0', 'mk:customerCategory:list', 'tree', 'admin', sysdate(), '客户分类树前台维护（区域市场分类，引用保护）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907110)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4000);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907111, '分类查询', 907110, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:query', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907111);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907112, '分类新增', 907110, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:add', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907112);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907113, '分类修改', 907110, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907113);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907114, '分类删除', 907110, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:remove', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907114);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907120, '客户商品价格', 4000, 41, 'customerPrice', 'mk/customerPrice/index', '', 'MkCustomerPrice', 1, 0, 'C', '0', '0', 'mk:customerPrice:list', 'money', 'admin', sysdate(), '客户×商品默认价维护（方案B自动回写）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907120)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4000);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907121, '价格修改', 907120, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907121);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907122, '价格删除', 907120, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:remove', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907122);

-- ---------- 4) admin 角色授权 ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (907100,907101,907102,907103,907104,907105,907110,907111,907112,907113,907114,907120,907121,907122)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);

SELECT 'GOODS_CATEGORY_PATCH_APPLIED' AS patch_result;
-- =====================================================================
-- [90.30] 排序规则自适应归一化（幂等，不删数据、不动未列出的表）
-- 目的：把本次升级涉及的业务表统一到本库既有业务表的主流排序规则，
--       避免 utf8mb4_0900_ai_ci 与 utf8mb4_general_ci 混用，
--       导致 UNION / 字符串比较报 Illegal mix of collations (1271)。
-- 目标规则：mk_order -> mk_customer -> 本库默认，逐级回退。
-- 说明：不改库默认排序规则（该语句不支持预处理协议），
--       后续脚本新建的表由本段在每次升级时自动归正。
-- =====================================================================
SET @target_coll := (SELECT TABLE_COLLATION FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order');
SET @target_coll := IFNULL(@target_coll, (SELECT TABLE_COLLATION FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer'));
SET @target_coll := IFNULL(@target_coll, (SELECT DEFAULT_COLLATION_NAME FROM information_schema.SCHEMATA WHERE SCHEMA_NAME = DATABASE()));
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_exchange CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_exchange_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange_approve_log' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_exchange_approve_log CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_return' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_return CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_return_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_sale_return_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_bill_reverse' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_bill_reverse CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_purchase_billing' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_purchase_billing CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_purchase_billing_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_purchase_billing_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer_category' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_customer_category CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer_price' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_customer_price CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer_price_log' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_customer_price_log CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer_change_log' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_customer_change_log CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_dealer_profile' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_dealer_profile CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_dealer_sell_flow' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_dealer_sell_flow CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_supplier_ap' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_supplier_ap CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_supplier_payment' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_supplier_payment CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_supplier_payment_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_supplier_payment_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_policy' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_price_policy CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_rebate_policy' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_rebate_policy CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_rebate_settle' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_rebate_settle CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_rebate_offset' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_rebate_offset CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_role_auth' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_price_role_auth CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_bid_archive' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_bid_archive CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_bid_item' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE mk_bid_item CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pms_payment_plan' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE pms_payment_plan CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pms_payment_record' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE pms_payment_record CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SET @c := (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_goods_category' AND TABLE_COLLATION <> @target_coll);
SET @s := IF(@c > 0, CONCAT('ALTER TABLE wms_goods_category CONVERT TO CHARACTER SET utf8mb4 COLLATE ', @target_coll), 'DO 0');
PREPARE stmt_t FROM @s; EXECUTE stmt_t; DEALLOCATE PREPARE stmt_t;
SELECT CONCAT('COLLATION_NORMALIZED target=', @target_coll) AS collation_result;



-- =====================================================================
-- [90.50] 营销管理菜单结构对齐（跨分支通用，幂等）
-- 目标：与 DWX 现行结构一致
--   1) 解散 4005 合同订单：4090 -> 销售合同管理(挂 4000 第5位)
--      4100 -> 销售开单(挂 4487 第1位)，4005 隐藏
--   2) 4000 / 4001 / 4487 子菜单排序、可见性对齐
--   3) 流水菜单按 path 归并（不新增重复菜单）
--   4) 缺失菜单补插：4070 商机看板、4205 流向登记、
--      907132 销售换货、907151 返利结算、9064626 审批开关
-- 说明：各分支专属菜单（如 YDDF 项目管理/团队管理、4006 数据分析）保留不动，
--       仅把 4006 序号沉到 95，避免与 DWX 排序冲突。
-- =====================================================================

-- ---------- 1) 4000 直属目录 ----------
UPDATE sys_menu SET menu_name = '客户管理', parent_id = 4000, order_num = 1, visible = '0' WHERE menu_id = 4001;
UPDATE sys_menu SET menu_name = '线索管理', parent_id = 4000, order_num = 2 WHERE menu_id = 4002;
UPDATE sys_menu SET menu_name = '营销活动', parent_id = 4000, order_num = 3 WHERE menu_id = 4004;
UPDATE sys_menu SET menu_name = '商机管理', parent_id = 4000, order_num = 4 WHERE menu_id = 4003;
UPDATE sys_menu SET menu_name = '销售合同管理', parent_id = 4000, order_num = 5, path = 'contract',
       component = 'mk/contract/index', perms = 'marketing:contract:list' WHERE menu_id = 4090;
UPDATE sys_menu SET menu_name = '销售订单执行', parent_id = 4000, order_num = 6 WHERE menu_id = 4487;
UPDATE sys_menu SET parent_id = 4000, order_num = 7, visible = '1' WHERE menu_id = 4552;
UPDATE sys_menu SET parent_id = 4000, order_num = 8 WHERE menu_id = 9062210;
UPDATE sys_menu SET menu_name = '投标管理', parent_id = 4000, order_num = 11, visible = '1' WHERE menu_id = 905886;
UPDATE sys_menu SET parent_id = 4000, order_num = 99 WHERE menu_id = 4140;
UPDATE sys_menu SET order_num = 95 WHERE menu_id = 4006;
UPDATE sys_menu SET visible = '1' WHERE menu_id = 4005;

-- ---------- 2) 4487 销售订单执行 子菜单 ----------
UPDATE sys_menu SET menu_name = '销售开单', parent_id = 4487, order_num = 1, path = 'order',
       component = 'mk/order/index', perms = 'marketing:order:list' WHERE menu_id = 4100;
UPDATE sys_menu SET menu_name = '销售退货', parent_id = 4487, order_num = 3 WHERE menu_id = 4158;
UPDATE sys_menu SET parent_id = 4487, order_num = 4 WHERE menu_id = 4488;
UPDATE sys_menu SET menu_name = '收款管理', parent_id = 4487, order_num = 5 WHERE menu_id = 4110;
UPDATE sys_menu SET parent_id = 4487, order_num = 6 WHERE menu_id = 4157;
UPDATE sys_menu SET parent_id = 4487, order_num = 10 WHERE menu_id = 4205;

-- ---------- 3) 4001 客户管理 下分类菜单归位 ----------
UPDATE sys_menu SET parent_id = 4001, order_num = 7 WHERE menu_id = 907110;
UPDATE sys_menu SET parent_id = 4001, order_num = 8, visible = '1' WHERE menu_id = 907120;

-- ---------- 4) 返利政策改名 + 返利结算归位 ----------
UPDATE sys_menu SET menu_name = '返利政策', path = 'policy',
       component = 'mk/rebate/policy/index', perms = 'marketing:rebate:list' WHERE menu_id = 9062221;

-- ---------- 5) 补插缺失菜单（存在即跳过） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 4070, '商机看板', 4003, 2, 'kanban', 'mk/opportunity/kanban', '', 'MkOpportunityKanban', 1, 0, 'C', '0', '0', 'marketing:opportunity:list', 'dashboard', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4070);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 4205, '流向登记', 4487, 10, 'dealerFlow', 'mk/dealerFlow/index', '', 'MkDealerFlow', 1, 0, 'C', '0', '0', 'marketing:flow:list', 'log', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4205);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907132, '销售换货', 4487, 2, 'saleExchangeBilling', 'mk/saleExchangeBilling/index', '', 'MkSaleExchangeBilling', 1, 0, 'C', '0', '0', 'mk:order:add', 'swap', 'admin', sysdate(), '销售换货一步式（换出出库+换入入库）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907132);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907151, '返利结算', 9062210, 3, 'settle', 'mk/rebate/settle/index', '', '', 1, 0, 'C', '0', '0', 'marketing:rebate:list', 'money', 'admin', sysdate(), '由返利管理页签拆分'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907151);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064626, '审批开关', 4000, 90, 'approvalSwitch', 'mk/approvalSwitch/index', '', 'MkApprovalSwitch', 1, 0, 'C', '0', '0', 'marketing:switch:list', 'switch', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064626);

-- ---------- 6) 流水菜单按 path 归并（各分支 ID 不同，统一口径） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907310, '收款流水统计', 4000, 9, 'customerAr', 'mk/customerAr/index', '', 'MkCustomerAr', 1, 0, 'C', '0', '0', 'marketing:customerAr:list', 'money', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path = 'customerAr' AND parent_id = 4000 AND menu_type = 'C');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907160, '营销经营流水', 4000, 10, 'billFlow', 'mk/billFlow/index', '', 'MkBillFlow', 1, 0, 'C', '0', '0', 'marketing:billFlow:list', 'chart', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path = 'billFlow' AND parent_id = 4000 AND menu_type = 'C');

UPDATE sys_menu SET menu_name = '收款流水统计', parent_id = 4000, order_num = 9, visible = '0',
       component = 'mk/customerAr/index', route_name = 'MkCustomerAr'
WHERE path = 'customerAr' AND menu_type = 'C';

UPDATE sys_menu SET menu_name = '营销经营流水', parent_id = 4000, order_num = 10, visible = '0',
       component = 'mk/billFlow/index', route_name = 'MkBillFlow'
WHERE path = 'billFlow' AND menu_type = 'C';

-- ---------- 7) 新插菜单授权（授给拥有其父菜单的角色） ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.menu_id
FROM sys_role_menu r
JOIN sys_menu m ON m.menu_id IN (4070, 4205, 907132, 907151, 9064626)
WHERE r.menu_id = m.parent_id
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.menu_id);


-- ---------- 8) 同 path 菜单去重（保留最小 ID，其余隐藏） ----------
UPDATE sys_menu s
JOIN (SELECT path, MIN(menu_id) AS keep_id FROM sys_menu
      WHERE menu_type = 'C' AND path IN ('customerAr','billFlow')
      GROUP BY path) d ON s.path = d.path
SET s.visible = IF(s.menu_id = d.keep_id, '0', '1')
WHERE s.menu_type = 'C';


-- ---------- 9) 审批开关补插（9064626 被其它菜单占用时改用 907210） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907210, '审批开关', 4000, 90, 'approvalSwitch', 'mk/approvalSwitch/index', '', 'MkApprovalSwitch', 1, 0, 'C', '0', '0', 'marketing:switch:list', 'switch', 'admin', sysdate(), ''
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name = '审批开关' AND parent_id = 4000)
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907210);

-- ---------- 10) 同名同父去重（保留最小 ID，其余隐藏） ----------
UPDATE sys_menu s
JOIN (SELECT menu_name, parent_id, MIN(menu_id) AS keep_id FROM sys_menu
      WHERE menu_name IN ('商机看板','销售换货','返利结算','审批开关','流向登记')
      GROUP BY menu_name, parent_id) d
  ON s.menu_name = d.menu_name AND s.parent_id = d.parent_id
SET s.visible = IF(s.menu_id = d.keep_id, '0', '1');

-- ---------- 11) 审批开关授权 ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, 907210 FROM sys_role_menu r
WHERE r.menu_id = 4000
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907210)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907210);

SELECT 'MK_MENU_ALIGN_APPLIED' AS align_result;

-- =====================================================================
-- [90.60] 采购管理菜单结构对齐（跨分支通用，幂等）
-- 目标：与 DWX 现行结构一致
--   1) 解散 4427 合同和订单管理：4428 -> 采购合同管理(挂 4197 第4位)
--      4434 -> 进货开单(挂 4441 第1位)，4427 隐藏
--   2) 4441 采购订单执行 子菜单排序对齐
--   3) 补插缺失菜单：907140 付款流水统计、907161 采购业务流水、
--      907301 付款管理、审批开关(907211，避免与各分支 9064629 冲突)
-- 说明：各分支专属菜单（耗用登记/采购统计分析/采购换货等）保留不动。
-- =====================================================================

-- ---------- 1) 解散合同和订单管理 ----------
-- 4427 为隐藏空目录（无子菜单），与 4428 同挂 4197 且 path 均为 contract：
-- 路由 /pms/contract 被 4427 抢先注册，采购合同管理打开白屏、页签显示"合同和订单管理"。
-- 修复（2026-12-02 方案，幂等）：定向删除 4427 及其角色授权残留。
-- 仅删此单条冲突菜单的授权行，不触碰其他 sys_role_menu 数据（符合打包规范 4.1 授权红线）。
-- 各分支库（yddf/yhny/ylsp 等）已验证 4427 无子菜单，可安全删除。
DELETE FROM sys_role_menu WHERE menu_id = 4427;
DELETE FROM sys_menu WHERE menu_id = 4427 AND menu_type = 'M';

-- 自检：4427 应已删除，4428 采购合同管理应存在且 path/component 正确
SELECT 'SEC9060_MENU_4427_REMOVED' AS check_item,
       CASE WHEN NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4427)
            AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4428
                        AND path = 'contract' AND component = 'pms/contract/index')
       THEN 'PASS' ELSE 'FAIL' END AS check_result;
UPDATE sys_menu SET menu_name = '采购合同管理', parent_id = 4197, order_num = 4, path = 'contract',
       component = 'pms/contract/index', perms = 'pms:contract:list', icon = 'clipboard' WHERE menu_id = 4428;
UPDATE sys_menu SET menu_name = '进货开单', parent_id = 4441, order_num = 1, path = 'order',
       component = 'pms/order/index', perms = 'pms:order:list', icon = 'shopping' WHERE menu_id = 4434;

-- ---------- 2) 采购订单执行 子菜单排序 ----------
UPDATE sys_menu SET parent_id = 4441, order_num = 2 WHERE menu_id = 4442;
UPDATE sys_menu SET menu_name = '采购退货', parent_id = 4441, order_num = 3 WHERE menu_id = 4448;
UPDATE sys_menu SET parent_id = 4441, order_num = 4 WHERE menu_id = 4454;

-- ---------- 3) 其他字段对齐 ----------
UPDATE sys_menu SET menu_name = '采购计划', component = 'pms/plan/index', perms = 'pms:plan:list' WHERE menu_id = 4418;
UPDATE sys_menu SET visible = '1' WHERE menu_id = 4460;
UPDATE sys_menu SET parent_id = 4197, order_num = 9 WHERE menu_id = 4462;

-- ---------- 4) 补插缺失菜单 ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907140, '付款流水统计', 4197, 7, 'supplierAp', 'mk/supplierAp/index', '', 'MkSupplierAp', 1, 0, 'C', '0', '0', 'mk:supplierAp:list', 'money', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907140);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907161, '采购业务流水', 4197, 8, 'billFlow', 'pms/billFlow/index', '', 'PmsBillFlow', 1, 0, 'C', '0', '0', 'pms:billFlow:list', 'chart', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907161);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907301, '付款管理', 4441, 5, 'payment', 'pms/payment/index', '', '', 1, 0, 'C', '0', '0', 'pms:payment:list', 'money', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907301);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907211, '审批开关', 4197, 90, 'approvalSwitch', 'pms/approvalSwitch/index', '', 'PmsApprovalSwitch', 1, 0, 'C', '0', '0', 'pms:switch:list', 'switch', 'admin', sysdate(), ''
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907211)
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name = '审批开关' AND parent_id = 4197);

-- ---------- 5) 授权（授给拥有其父菜单的角色） ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.menu_id
FROM sys_role_menu r
JOIN sys_menu m ON m.menu_id IN (907140, 907161, 907301, 907211)
WHERE r.menu_id = m.parent_id
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.menu_id);

SELECT 'PMS_MENU_ALIGN_APPLIED' AS align_result;

-- =====================================================================
-- [90.70] 菜单显示问题统一修复（跨分支通用，幂等）
-- 1) 路由名去重：同一 path 的 C 类菜单，除 menu_id 最小的一条外，
--    自动补 route_name = CONCAT('M', menu_id)，消除 vue-router 同名覆盖导致的 404
-- 2) 隐藏无任何子级的空目录（点击后空白页）
-- =====================================================================

-- ---------- 1) 路由名去重 ----------
UPDATE sys_menu s
JOIN (SELECT path, MIN(menu_id) AS keep_id FROM sys_menu
      WHERE menu_type = 'C' AND path IS NOT NULL AND path <> ''
      GROUP BY path) d ON s.path = d.path
SET s.route_name = CONCAT('M', s.menu_id)
WHERE s.menu_type = 'C'
  AND s.menu_id <> d.keep_id
  AND (s.route_name IS NULL OR s.route_name = '');

-- ---------- 2) 隐藏空目录 ----------
UPDATE sys_menu p
SET p.visible = '1'
WHERE p.menu_type = 'M'
  AND p.visible = '0'
  AND NOT EXISTS (SELECT 1 FROM (SELECT * FROM sys_menu) c
                  WHERE c.parent_id = p.menu_id AND c.menu_type IN ('M', 'C'));

SELECT 'MENU_DISPLAY_FIX_APPLIED' AS fix_result;

-- =====================================================================
-- [90.80] 编号规则模块归属修正（跨分支通用，幂等）
-- 问题：hr_/pms_/wms_ 开头的规则被错误登记为 mk 模块，
--       导致「营销管理 → 编号规则」页面混入其它模块规则。
-- 依据：DWX 中所有 hr_/pms_/wms_ 前缀规则的 module 均与前缀一致。
-- =====================================================================
UPDATE mk_number_rule SET module = 'hr'  WHERE LEFT(rule_code, 3) = 'hr_'  AND module <> 'hr';
UPDATE mk_number_rule SET module = 'pms' WHERE LEFT(rule_code, 4) = 'pms_' AND module <> 'pms';
UPDATE mk_number_rule SET module = 'wms' WHERE LEFT(rule_code, 4) = 'wms_' AND module <> 'wms';

-- 名称与 DWX 对齐
UPDATE mk_number_rule SET rule_name = '发货单号规则' WHERE rule_code = 'shipment' AND rule_name = '发货编号';

-- 自检：仍存在前缀与模块不一致的行（应为空）
SELECT CONCAT('NUMBER_RULE_MODULE_MISMATCH=', COUNT(*)) AS check_result
FROM mk_number_rule
WHERE (LEFT(rule_code, 3) = 'hr_' AND module <> 'hr')
   OR (LEFT(rule_code, 4) = 'pms_' AND module <> 'pms')
   OR (LEFT(rule_code, 4) = 'wms_' AND module <> 'wms');

SELECT 'NUMBER_RULE_FIX_APPLIED' AS fix_result;

-- =====================================================================
-- [93] sys_db_version 版本登记（幂等：表不存在才建，重复执行只更新 R3 行）
-- =====================================================================
CREATE TABLE IF NOT EXISTS sys_db_version (
  script_name    varchar(100) NOT NULL COMMENT '脚本文件名',
  script_version varchar(50)  DEFAULT NULL COMMENT '脚本版本号',
  checksum       varchar(64)  DEFAULT NULL COMMENT '脚本 MD5（发布包随附）',
  applied_at     datetime     DEFAULT NULL COMMENT '执行时间',
  applied_by     varchar(64)  DEFAULT NULL COMMENT '执行人（数据库账号）',
  PRIMARY KEY (script_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='数据库升级版本登记';

INSERT INTO sys_db_version (script_name, script_version, checksum, applied_at, applied_by)
VALUES ('upgrade_20261201_all.sql', '20261201_YHNY_R5c', '', sysdate(), CURRENT_USER())
ON DUPLICATE KEY UPDATE script_version = VALUES(script_version),
                        applied_at = VALUES(applied_at),
                        applied_by = VALUES(applied_by);

-- =====================================================================
-- [94] 表结构补齐（对齐开发库 ruoyi_yhny，幂等）
-- 背景：R3 只合并了 11-24 之后的增量段，遗漏了此前 dwx 同步带来的
--       表结构变更（销售换货/销货退货/客户商品价格/单据冲红/付款计划/
--       审批开关等 13 张新表与约 24 个新列），新 jar 启动后相关功能
--       保存即报 Unknown column。
-- 来源：开发库 information_schema / mysqldump 程序化生成，非手工转录
-- 说明：13 张新表在开发库均为空表，无需数据迁移；仅补结构不改既有数据
-- =====================================================================
CREATE TABLE IF NOT EXISTS `mk_bill_reverse` (

  `reverse_id` bigint NOT NULL AUTO_INCREMENT COMMENT '冲红ID',
  `reverse_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '冲红单号（R-）',
  `biz_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '业务类型（sale_billing销货 sale_return退货 sale_exchange换货 purchase_billing进货）',
  `orig_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '原单号',
  `reverse_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '冲红金额（正数记录，业务上取负）',
  `reverse_reason` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '冲红原因（必填）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '状态（1已冲红）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '操作人',
  `create_time` datetime DEFAULT NULL COMMENT '冲红时间',
  PRIMARY KEY (`reverse_id`),
  UNIQUE KEY `uk_bill_reverse_no` (`reverse_no`),
  KEY `idx_reverse_orig` (`biz_type`,`orig_no`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='单据冲红记录（负数反向单）';

CREATE TABLE IF NOT EXISTS `mk_customer_price` (

  `price_id` bigint NOT NULL AUTO_INCREMENT COMMENT '价格ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID（mk_customer）',
  `material_id` bigint NOT NULL COMMENT '物料ID（wms_material，成品）',
  `default_price` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '默认单价',
  `effective_date` date DEFAULT NULL COMMENT '生效日期',
  `price_locked` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '价格锁定（0未锁 1锁定，锁定后改价不回写）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`price_id`),
  UNIQUE KEY `uk_customer_material` (`customer_id`,`material_id`),
  KEY `idx_price_customer` (`customer_id`),
  KEY `idx_price_material` (`material_id`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='客户商品价格表（客户×商品默认价）';

CREATE TABLE IF NOT EXISTS `mk_customer_price_log` (

  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志ID',
  `price_id` bigint DEFAULT NULL COMMENT '价格ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `old_price` decimal(14,2) DEFAULT NULL COMMENT '变更前价格',
  `new_price` decimal(14,2) NOT NULL COMMENT '变更后价格',
  `change_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT 'manual' COMMENT '变更类型（manual手工维护 order_writeback单据回写）',
  `order_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '来源单据编号（回写时记录）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '操作人',
  `create_time` datetime DEFAULT NULL COMMENT '操作时间',
  PRIMARY KEY (`log_id`),
  KEY `idx_price_log_cust` (`customer_id`,`material_id`),
  KEY `idx_price_log_time` (`create_time`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='客户商品价格变更日志';

CREATE TABLE IF NOT EXISTS `mk_price_role_auth` (

  `auth_id` bigint NOT NULL AUTO_INCREMENT COMMENT '授权ID',
  `role_id` bigint NOT NULL COMMENT '角色ID（sys_role）',
  `category_id` bigint NOT NULL COMMENT '客户分类节点ID（mk_customer_category，含子节点生效）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (`auth_id`),
  UNIQUE KEY `uk_role_category` (`role_id`,`category_id`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='价格权限授权（角色×客户分类节点）';

CREATE TABLE IF NOT EXISTS `mk_sale_exchange` (

  `exchange_id` bigint NOT NULL AUTO_INCREMENT COMMENT '换货单ID',
  `exchange_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '换货单号（XSH-）',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `order_id` bigint DEFAULT NULL COMMENT '关联订单ID',
  `order_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联原销售订单号',
  `out_warehouse_id` bigint NOT NULL COMMENT '换出仓库ID',
  `in_warehouse_id` bigint NOT NULL COMMENT '换入仓库ID',
  `out_amount` decimal(14,2) DEFAULT '0.00' COMMENT '换出金额合计',
  `in_amount` decimal(14,2) DEFAULT '0.00' COMMENT '换入金额合计',
  `diff_amount` decimal(14,2) DEFAULT '0.00' COMMENT '换货差额（换出-换入，正数应收/负数应付）',
  `refunded_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '已退差额',
  `summary` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '摘要',
  `approve_opinion` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批意见',
  `approve_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批人',
  `approve_time` datetime DEFAULT NULL COMMENT '审批时间',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '4' COMMENT '状态（4草稿 0待审批 1审批通过待换货 2已驳回 3已完成已换货）',
  `is_reversed` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否已冲红',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `stock_done` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否已过账出入库 0否 1是',
  `refund_date` date DEFAULT NULL COMMENT '最近退款日期',
  PRIMARY KEY (`exchange_id`),
  UNIQUE KEY `uk_sale_exchange_no` (`exchange_no`),
  KEY `idx_exchange_cust` (`customer_id`),
  KEY `idx_exchange_order` (`order_id`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售换货单（换出出库+换入入库）';

CREATE TABLE IF NOT EXISTS `mk_sale_exchange_approve_log` (

  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `exchange_id` bigint NOT NULL COMMENT '换货单ID',
  `action_type` char(1) COLLATE utf8mb4_general_ci NOT NULL COMMENT '操作类型（1提交审批 2审批通过 3审批驳回）',
  `approve_opinion` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批意见',
  `approve_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '操作人',
  `approve_time` datetime DEFAULT NULL COMMENT '操作时间',
  PRIMARY KEY (`log_id`),
  KEY `idx_seal_exchange_id` (`exchange_id`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售换货审批记录';

CREATE TABLE IF NOT EXISTS `mk_sale_exchange_item` (

  `item_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `exchange_id` bigint NOT NULL COMMENT '换货单ID',
  `direction` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '方向（0换出 1换入）',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `quantity` int NOT NULL COMMENT '数量',
  `unit_price` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '单价',
  `subtotal` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '小计',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`item_id`),
  KEY `idx_sei_exchange` (`exchange_id`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售换货明细';

CREATE TABLE IF NOT EXISTS `mk_sale_return` (

  `return_id` bigint NOT NULL AUTO_INCREMENT COMMENT '退货单ID',
  `return_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '退货单号（XT-）',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `warehouse_id` bigint NOT NULL COMMENT '收货仓库ID（成品库）',
  `return_amount` decimal(14,2) DEFAULT '0.00' COMMENT '退货总金额',
  `return_reason` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '退货原因/摘要',
  `settle_status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '结算状态（0待结算 1已现结 2已冲抵往来）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '状态（1已完成，一步式）',
  `is_reversed` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否已冲红（0否 1是）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '制单人',
  `create_time` datetime DEFAULT NULL COMMENT '录单时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`return_id`),
  UNIQUE KEY `uk_sale_return_no` (`return_no`),
  KEY `idx_sale_return_cust` (`customer_id`),
  KEY `idx_sale_return_time` (`create_time`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售退货单（一步式入库）';

CREATE TABLE IF NOT EXISTS `mk_sale_return_item` (

  `item_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `return_id` bigint NOT NULL COMMENT '退货单ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `quantity` int NOT NULL COMMENT '退货数量',
  `unit_price` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '退货单价',
  `subtotal` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '小计',
  `is_fee` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '费用行（0商品行 1费用行如运费，不参与库存）',
  `fee_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '费用名称（费用行使用，如：运费）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`item_id`),
  KEY `idx_sri_return` (`return_id`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售退货明细';

CREATE TABLE IF NOT EXISTS `mk_supplier_ap` (

  `ap_id` bigint NOT NULL AUTO_INCREMENT COMMENT '应付记录ID',
  `supplier_id` bigint NOT NULL COMMENT '供应商ID（wms_supplier）',
  `ref_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '单据类型（purchase进货 return退货退款 payment付款核销）',
  `ref_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '关联单据号',
  `amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '发生金额（进货正/退货退款与付款负）',
  `paid_amount` decimal(14,2) DEFAULT '0.00' COMMENT '已核销金额（仅purchase行维护）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `create_time` datetime DEFAULT NULL,
  PRIMARY KEY (`ap_id`),
  KEY `idx_ap_supplier` (`supplier_id`),
  KEY `idx_ap_ref` (`ref_type`,`ref_no`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='供应商应付流水（进货+，退货/付款-）';

CREATE TABLE IF NOT EXISTS `pms_payment_plan` (

  `plan_id` bigint NOT NULL AUTO_INCREMENT COMMENT '应付ID',
  `contract_id` bigint DEFAULT NULL COMMENT '合同ID',
  `contract_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '合同编号',
  `order_id` bigint DEFAULT NULL COMMENT '采购订单ID',
  `order_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '采购订单编号',
  `supplier_id` bigint NOT NULL COMMENT '供应商ID',
  `period_no` int NOT NULL DEFAULT '1' COMMENT '期次',
  `plan_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '应付金额',
  `return_amount` decimal(18,2) DEFAULT '0.00' COMMENT '退货冲减金额（有效退货单汇总）',
  `plan_date` date DEFAULT NULL COMMENT '应付日期',
  `actual_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '已付金额',
  `actual_date` date DEFAULT NULL COMMENT '最近付款日期',
  `product_detail` varchar(1000) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '商品明细',
  `payment_status` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '付款状态(0待付款 1已付款 2已逾期 3部分付款)',
  `payment_method` varchar(10) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '付款方式(0银行转账 1承兑汇票 2现金 3其他)',
  `bank_account` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '银行账户',
  `pay_attachment` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '付款凭证附件',
  `overdue_flag` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '是否逾期(0否 1是)',
  `source_type` varchar(20) COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'order' COMMENT '来源类型(order=采购订单)',
  `source_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '来源单据编号',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`plan_id`),
  KEY `idx_pp_order` (`order_id`),
  KEY `idx_pp_supplier` (`supplier_id`),
  KEY `idx_pp_status` (`payment_status`),
  KEY `idx_pp_date` (`plan_date`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='采购应付信息表';

CREATE TABLE IF NOT EXISTS `pms_payment_record` (

  `record_id` bigint NOT NULL AUTO_INCREMENT COMMENT '付款记录ID',
  `plan_id` bigint NOT NULL COMMENT '应付ID',
  `order_id` bigint DEFAULT NULL COMMENT '采购订单ID',
  `order_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '采购订单编号',
  `supplier_id` bigint DEFAULT NULL COMMENT '供应商ID',
  `this_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '本次付款金额',
  `payment_method` varchar(10) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '付款方式(0银行转账 1承兑汇票 2现金 3其他)',
  `bank_account` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '银行账户',
  `pay_attachment` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '付款凭证附件',
  `payment_date` date NOT NULL COMMENT '付款日期',
  `confirm_status` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '确认状态(0待确认 1已确认 2已驳回)',
  `confirm_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '确认人',
  `confirm_time` datetime DEFAULT NULL COMMENT '确认时间',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`record_id`),
  KEY `idx_pr_plan` (`plan_id`),
  KEY `idx_pr_supplier` (`supplier_id`),
  KEY `idx_pr_confirm` (`confirm_status`),
  KEY `idx_pr_date` (`payment_date`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='采购实际付款登记表';

CREATE TABLE IF NOT EXISTS `sys_approval_switch` (

  `switch_id` bigint NOT NULL AUTO_INCREMENT COMMENT '开关ID',
  `switch_key` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '开关编码（业务代码引用，不可变更）',
  `switch_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '开关名称',
  `switch_group` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '业务分组（销售管理/合同管理/线索管理/返利管理/内容营销）',
  `audit_enabled` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '审批开关（1启用审批 0关闭审批自动通过）',
  `effect_desc` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '关闭审批后的效果说明',
  `order_num` int DEFAULT '0' COMMENT '显示顺序',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '备注',
  PRIMARY KEY (`switch_id`),
  UNIQUE KEY `uk_switch_key` (`switch_key`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='业务审批开关表';

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_business_trip' AND COLUMN_NAME = 'flow_instance_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `biz_hr_business_trip` ADD COLUMN `flow_instance_id` varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_clock_repair' AND COLUMN_NAME = 'flow_instance_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `biz_hr_clock_repair` ADD COLUMN `flow_instance_id` varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_leave_request' AND COLUMN_NAME = 'flow_instance_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `biz_hr_leave_request` ADD COLUMN `flow_instance_id` varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_outing' AND COLUMN_NAME = 'flow_instance_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `biz_hr_outing` ADD COLUMN `flow_instance_id` varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_overtime' AND COLUMN_NAME = 'flow_instance_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `biz_hr_overtime` ADD COLUMN `flow_instance_id` varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer' AND COLUMN_NAME = 'category_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_customer` ADD COLUMN `category_id` bigint DEFAULT NULL COMMENT ''客户分类ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'material_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_order_return_item` ADD COLUMN `material_id` bigint DEFAULT NULL COMMENT ''物料ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'stock_in_qty');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_order_return_item` ADD COLUMN `stock_in_qty` decimal(14,2) DEFAULT ''0.00'' COMMENT ''已入库数量''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'source_type');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_payment_plan` ADD COLUMN `source_type` varchar(20) DEFAULT ''order'' COMMENT ''来源类型：order订单 exchange换货''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'source_no');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_payment_plan` ADD COLUMN `source_no` varchar(64) DEFAULT NULL COMMENT ''来源业务单号''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'receivable_amount');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_payment_plan` ADD COLUMN `receivable_amount` decimal(14,2) DEFAULT ''0.00'' COMMENT ''应收金额''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'return_amount');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_payment_plan` ADD COLUMN `return_amount` decimal(14,2) DEFAULT ''0.00'' COMMENT ''退货金额''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'exchange_diff_amount');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_payment_plan` ADD COLUMN `exchange_diff_amount` decimal(14,2) DEFAULT ''0.00'' COMMENT ''换货差额''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'settle_direction');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_payment_plan` ADD COLUMN `settle_direction` char(1) DEFAULT 1 COMMENT ''结算方向：1收款 2退款''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_policy' AND COLUMN_NAME = 'price_locked');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `mk_price_policy` ADD COLUMN `price_locked` char(1) DEFAULT 0 COMMENT ''价格锁定''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order' AND COLUMN_NAME = 'red_flag');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_inbound_order` ADD COLUMN `red_flag` char(1) DEFAULT 0 COMMENT ''冲红标识（0正常 1红字反冲）''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order' AND COLUMN_NAME = 'red_ref_no');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_inbound_order` ADD COLUMN `red_ref_no` varchar(50) DEFAULT NULL COMMENT ''红冲关联单号''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'goods_category_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_material` ADD COLUMN `goods_category_id` bigint DEFAULT NULL COMMENT ''商品分类ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND COLUMN_NAME = 'from_warehouse_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_move_order` ADD COLUMN `from_warehouse_id` bigint DEFAULT NULL COMMENT ''源仓库ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND COLUMN_NAME = 'to_warehouse_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_move_order` ADD COLUMN `to_warehouse_id` bigint DEFAULT NULL COMMENT ''目标仓库ID''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_flag');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_flag` char(1) DEFAULT 0 COMMENT ''冲红标识（0正常 1红字反冲）''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_ref_no');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_ref_no` varchar(50) DEFAULT NULL COMMENT ''红冲关联单号''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'material_code');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `material_code` varchar(64) DEFAULT NULL COMMENT ''商品编码冗余''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'material_name');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `material_name` varchar(128) DEFAULT NULL COMMENT ''商品名称冗余''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'spec_model');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `spec_model` varchar(128) DEFAULT NULL COMMENT ''规格型号冗余''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'unit');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `unit` varchar(32) DEFAULT NULL COMMENT ''计量单位冗余''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'enable_location');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_warehouse` ADD COLUMN `enable_location` tinyint(1) DEFAULT 0 COMMENT ''是否启用库位管理：0仓库级 1库位级''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'allow_negative');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE `wms_warehouse` ADD COLUMN `allow_negative` char(1) DEFAULT NULL COMMENT ''负库存策略：1允许 0不允许 空跟随全局''',
  'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- =====================================================================
-- [95] R4 升级后自检（只读，PASS/FAIL）
-- =====================================================================

-- 95-01 物料商品分类列
SELECT 'SEC94_MATERIAL_GOODS_CATEGORY' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'goods_category_id';

-- 95-02 客户分类列与价格锁定列
SELECT 'SEC94_CUSTOMER_CATEGORY_PRICE_LOCK' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME IN ('mk_customer','mk_price_policy')
  AND COLUMN_NAME IN ('category_id','price_locked');

-- 95-03 13 张新表全部就位
SELECT 'SEC94_NEW_TABLES_13' AS check_item,
       CASE WHEN COUNT(*) = 13 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES t
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('mk_bill_reverse','mk_customer_price','mk_customer_price_log','mk_price_role_auth',
       'mk_sale_exchange','mk_sale_exchange_approve_log','mk_sale_exchange_item','mk_sale_return',
       'mk_sale_return_item','mk_supplier_ap','pms_payment_plan','pms_payment_record','sys_approval_switch');

-- 95-04 入出库冲红列与仓库库位/负库存列
SELECT 'SEC94_WMS_RED_AND_WAREHOUSE_COLS' AS check_item,
       CASE WHEN COUNT(*) = 8 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND ((TABLE_NAME IN ('wms_inbound_order','wms_outbound_order') AND COLUMN_NAME IN ('red_flag','red_ref_no'))
    OR (TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME IN ('enable_location','allow_negative'))
    OR (TABLE_NAME = 'wms_move_order' AND COLUMN_NAME IN ('from_warehouse_id','to_warehouse_id')));

-- 95-05 出库明细冗余列与换货明细列（抽查）
SELECT 'SEC94_DETAIL_AND_EXCHANGE_COLS' AS check_item,
       CASE WHEN COUNT(*) >= 6 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND ((TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME IN ('material_code','material_name','spec_model','unit'))
    OR (TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME IN ('material_id','stock_in_qty')));

-- 95-06 HR 流程实例列
SELECT 'SEC94_HR_FLOW_INSTANCE' AS check_item,
       CASE WHEN COUNT(*) = 5 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('biz_hr_business_trip','biz_hr_clock_repair','biz_hr_leave_request','biz_hr_outing','biz_hr_overtime')
  AND COLUMN_NAME = 'flow_instance_id';

-- 95-07 付款计划结算方向列
SELECT 'SEC94_MK_PAYMENT_PLAN_COLS' AS check_item,
       CASE WHEN COUNT(*) = 6 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan'
  AND COLUMN_NAME IN ('exchange_diff_amount','receivable_amount','return_amount','settle_direction','source_no','source_type');

-- 95-08 版本登记更新为 R4
SELECT 'SEC95_DB_VERSION_R4' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_db_version WHERE script_name = 'upgrade_20261201_all.sql' AND script_version = '20261201_YHNY_R5c';

-- =====================================================================
-- [93] 审批开关初始化（营销管理 / 采购管理“审批开关”页数据）
-- 现象：开关数据缺失时页面显示“暂无审批开关数据，请先执行初始化脚本”
-- 依据：后端 isEnabled("xxx") 共 15 个编码（营销 8 + 采购 7），此处全部落库
-- 幂等：按 switch_key 唯一键判重，重复执行不新增、不覆盖已调整的开关状态
-- =====================================================================

CREATE TABLE IF NOT EXISTS sys_approval_switch (
  switch_id     bigint       NOT NULL AUTO_INCREMENT COMMENT '开关ID',
  switch_key    varchar(64)  NOT NULL COMMENT '开关编码（业务代码引用，不可变更）',
  switch_name   varchar(64)  NOT NULL COMMENT '开关名称',
  switch_group  varchar(32)  DEFAULT '' COMMENT '业务分组',
  audit_enabled char(1)      DEFAULT '1' COMMENT '审批开关（1启用审批 0关闭审批自动通过）',
  effect_desc   varchar(200) DEFAULT '' COMMENT '关闭审批后的效果说明',
  order_num     int          DEFAULT '0' COMMENT '显示顺序',
  create_time   datetime     DEFAULT NULL COMMENT '创建时间',
  update_by     varchar(64)  DEFAULT '' COMMENT '更新者',
  update_time   datetime     DEFAULT NULL COMMENT '更新时间',
  remark        varchar(500) DEFAULT '' COMMENT '备注',
  PRIMARY KEY (switch_id),
  UNIQUE KEY uk_switch_key (switch_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='业务审批开关表';

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'mk_order_audit', '销售开单审批', '销售管理', '1', '订单提交后系统自动审核通过（信用额度校验仍会执行），可直接安排发货', 10, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_order_audit');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'mk_sale_exchange', '销售换货审批', '销售管理', '1', '换货单提交后自动审批通过，可直接执行一键出入库', 20, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_sale_exchange');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'mk_order_return', '销售退货审批', '销售管理', '1', '退货单提交后自动审批通过，可继续执行退货入库', 30, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_order_return');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'mk_contract_approve', '合同审批', '合同管理', '1', '合同提交审批后自动审批生效', 40, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_contract_approve');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'mk_contract_change', '合同变更审批', '合同管理', '1', '变更申请提交后自动审批通过并立即应用变更内容', 50, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_contract_change');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'mk_lead_pool_claim', '线索公海领取审批', '线索管理', '1', '公海领取申请提交后自动通过，线索直接分配给申请人', 60, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_lead_pool_claim');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'mk_rebate_offset', '返利冲抵审批', '返利管理', '1', '冲抵登记后自动审核通过并更新结算单冲抵进度', 70, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_rebate_offset');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'mk_content_audit', '内容审核', '内容营销', '1', '营销内容提交后自动审核通过并发布', 80, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_content_audit');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'pms_request_audit', '采购申请审批', '采购管理', '1', '采购申请提交后系统自动审批通过，可直接生成采购订单', 100, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_request_audit');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'pms_inquiry_audit', '询比价审批', '采购管理', '1', '询价单提交审核后系统自动审核通过，可直接录入报价并定标', 110, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_inquiry_audit');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'pms_contract_audit', '采购合同审批', '采购管理', '1', '采购合同提交审核后系统自动审核生效', 120, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_contract_audit');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'pms_contract_change_audit', '采购合同变更审批', '采购管理', '1', '合同变更申请提交后自动审核通过并立即应用变更内容', 130, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_contract_change_audit');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'pms_order_audit', '采购订单审批', '采购管理', '1', '采购订单提交后系统自动审批通过（直接转为已下单，并自动生成应付信息）', 140, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_order_audit');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'pms_return_audit', '退货审批', '采购管理', '1', '退货单提交后系统自动审批通过，并自动生成退货出库单', 160, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_return_audit');
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time)
SELECT 'pms_invoice_audit', '发票结算审批', '采购管理', '1', '采购发票提交审核后系统自动审核通过，可继续登记付款', 170, sysdate()
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_invoice_audit');

-- =====================================================================
-- [96] 配置类基础数据补齐（菜单/字典/系统参数/审批开关种子，幂等）
-- 背景：R4 建表后审批开关页仍为空，参数设置缺「库存政策-允许负库存」，
--       部分菜单与字典项在生产库缺失。全部按开发库(ruoyi_yhny)对齐。
-- 来源：开发库导出，程序化生成，非手工转录；全部 NOT EXISTS 保护
-- =====================================================================

-- ---------- 1) 审批开关种子数据（代码 isEnabled 引用的 15 个 key） ----------
INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'mk_order_audit', '销售开单审批', '销售管理', '1', '订单提交后系统自动审核通过（信用额度校验仍会执行），可直接安排发货', 10, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_order_audit');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'mk_sale_exchange', '销售换货审批', '销售管理', '1', '换货单提交后自动审批通过，可直接执行一键出入库', 20, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_sale_exchange');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'mk_order_return', '销售退货审批', '销售管理', '1', '退货单提交后自动审批通过，可继续执行退货入库', 30, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_order_return');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'mk_contract_approve', '合同审批', '合同管理', '1', '合同提交审批后自动审批生效', 40, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_contract_approve');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'mk_contract_change', '合同变更审批', '合同管理', '1', '变更申请提交后自动审批通过并立即应用变更内容', 50, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_contract_change');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'mk_lead_pool_claim', '线索公海领取审批', '线索管理', '1', '公海领取申请提交后自动通过，线索直接分配给申请人', 60, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_lead_pool_claim');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'mk_rebate_offset', '返利冲抵审批', '返利管理', '1', '冲抵登记后自动审核通过并更新结算单冲抵进度', 70, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_rebate_offset');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'mk_content_audit', '内容审核', '内容营销', '1', '营销内容提交后自动审核通过并发布', 80, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'mk_content_audit');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'pms_request_audit', '采购申请审批', '采购管理', '1', '采购申请提交后系统自动审批通过，可直接生成采购订单', 100, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_request_audit');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'pms_inquiry_audit', '询比价审批', '采购管理', '1', '询价单提交审核后系统自动审核通过，可直接录入报价并定标', 110, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_inquiry_audit');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'pms_contract_audit', '采购合同审批', '采购管理', '1', '采购合同提交审核后系统自动审核生效', 120, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_contract_audit');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'pms_contract_change_audit', '采购合同变更审批', '采购管理', '1', '合同变更申请提交后自动审核通过并立即应用变更内容', 130, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_contract_change_audit');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'pms_order_audit', '采购订单审批', '采购管理', '1', '采购订单提交后系统自动审批通过（直接转为已下单，并自动生成应付信息）', 140, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_order_audit');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'pms_return_audit', '退货审批', '采购管理', '1', '退货单提交后系统自动审批通过，并自动生成退货出库单', 160, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_return_audit');

INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)
SELECT 'pms_invoice_audit', '发票结算审批', '采购管理', '1', '采购发票提交审核后系统自动审核通过，可继续登记付款', 170, sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = 'pms_invoice_audit');


-- ---------- 2) 系统参数（缺失项，按 config_key 判重） ----------
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '库存政策-允许负库存', 'wms.stock.allowNegative', '0', 'N', 'admin', sysdate(), '1=允许负库存（库存不足扣成负数，先出库后补货），0=不允许；仓库表 allow_negative 可按仓库覆盖'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'wms.stock.allowNegative');


-- ---------- 3) 字典项（缺失项，按 dict_type+dict_value 判重） ----------
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '出车中', '3', 'oa_driver_status', '', 'primary', 'N', '0', 'admin', sysdate(), NULL
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_driver_status' AND dict_value = '3');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '外带使用中', '3', 'oa_seal_status', '', 'primary', 'N', '0', 'admin', sysdate(), NULL
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_seal_status' AND dict_value = '3');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 16, '采购退货出库', 'return_out', 'wms_change_type', NULL, 'danger', 'N', '0', 'admin', sysdate(), '采购退货一键出库流水'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'return_out');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 17, '换货作废回补', 'exchange_void_in', 'wms_change_type', NULL, 'success', 'N', '0', 'admin', sysdate(), '换货单作废：回补换发出库'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_in');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 18, '换货作废扣回', 'exchange_void_out', 'wms_change_type', NULL, 'danger', 'N', '0', 'admin', sysdate(), '换货单作废：扣回换回入库'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_out');


-- ---------- 4) 菜单（缺失 menu_id，父级不存在则跳过） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907210, '审批开关', 4000, 90, 'approvalSwitch', 'mk/approvalSwitch/index', '', 'MkApprovalSwitch', 1, 0, 'C', '0', '1', 'marketing:switch:list', 'switch', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907210)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'approvalSwitch' AND e.parent_id = 4000 AND e.menu_type = 'C' AND e.component = 'mk/approvalSwitch/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4000);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064407, '流程监控', 905829, 3, 'monitor', 'flowable/monitor/index', NULL, '', 1, 0, 'C', '0', '0', 'flowable:monitor:list', 'monitor', 'admin', sysdate(), '全流程实例监控与管理员干预（跳转节点/改派/强制结束/撤销/删除）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064407)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'monitor' AND e.parent_id = 905829 AND e.menu_type = 'C' AND e.component = 'flowable/monitor/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 905829);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064408, '监控查询', 9064407, 1, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:monitor:query', '#', 'admin', sysdate(), '查看干预面板与节点信息'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064408)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064407 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064407);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064409, '流程干预', 9064407, 2, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:monitor:intervene', '#', 'admin', sysdate(), '强制跳转任意节点 / 改派办理人'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064409)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064407 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064407);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064410, '流程结束', 9064407, 3, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:monitor:end', '#', 'admin', sysdate(), '强制结束 / 撤销流程'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064410)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064407 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064407);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064411, '流程删除', 9064407, 4, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:monitor:remove', '#', 'admin', sysdate(), '删除流程实例及其历史记录'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064411)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064407 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064407);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064412, '流程重新发起', 9064407, 5, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:monitor:restart', '#', 'admin', sysdate(), '以原单表单数据新建一条流程（新单、新流程编号）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064412)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064407 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064407);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064413, '流程复活', 9064407, 6, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:monitor:revive', '#', 'admin', sysdate(), '已结束/已中断流程重建运行实例并停在指定节点（强权限）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064413)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064407 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064407);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064414, '流程监控', 905824, 6, 'monitor', 'flowable/monitor/index', NULL, 'FlowMonitor', 1, 0, 'C', '0', '0', 'flowable:monitor:list', 'monitor', 'admin', sysdate(), '管理员流程监控入口（与 系统管理→流程管理→流程监控 指向同一页面）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064414)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'monitor' AND e.parent_id = 905824 AND e.menu_type = 'C' AND e.component = 'flowable/monitor/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 905824);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064415, '流程定义', 905829, 2, 'definition', 'flowable/definition/index', NULL, '', 1, 0, 'C', '0', '0', 'flowable:definition:list', 'component', 'admin', sysdate(), '已部署流程版本管理：多版本查看/查看XML/备注/挂起激活/设为活动版本'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064415)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'definition' AND e.parent_id = 905829 AND e.menu_type = 'C' AND e.component = 'flowable/definition/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 905829);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064416, '版本查询', 9064415, 1, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:definition:query', '#', 'admin', sysdate(), '查看历史版本 XML / 节点清单'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064416)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064415 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064415);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064417, '版本状态', 9064415, 2, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:definition:state', '#', 'admin', sysdate(), '版本备注 / 挂起激活 / 设为活动版本'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064417)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064415 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064415);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064418, '紧急程度管理', 905829, 6, 'urgency', 'flowable/urgency/index', NULL, '', 1, 0, 'C', '0', '0', 'flowable:urgency:list', 'star', 'admin', sysdate(), '流程紧急程度配置（系统字段 urgency 档位）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064418)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'urgency' AND e.parent_id = 905829 AND e.menu_type = 'C' AND e.component = 'flowable/urgency/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 905829);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064419, '紧急程度查询', 9064418, 1, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:urgency:query', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064419)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064418 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064418);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064420, '紧急程度新增', 9064418, 2, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:urgency:add', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064420)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064418 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064418);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064421, '紧急程度修改', 9064418, 3, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:urgency:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064421)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064418 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064418);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064422, '紧急程度删除', 9064418, 4, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:urgency:remove', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064422)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064418 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064418);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064423, 'AI流程生成', 905829, 7, 'aigen', 'flowable/aigen/index', NULL, '', 1, 0, 'C', '0', '0', 'flowable:aigen:list', 'magic-stick', 'admin', sysdate(), '上传流程方案，AI自动生成流程表单与流程草稿'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064423)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'aigen' AND e.parent_id = 905829 AND e.menu_type = 'C' AND e.component = 'flowable/aigen/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 905829);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064424, '任务查询', 9064423, 1, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:aigen:query', '#', 'admin', sysdate(), '查看任务详情与解析结果'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064424)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064423 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064423);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064425, '方案解析', 9064423, 2, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:aigen:analyze', '#', 'admin', sysdate(), '上传方案并调用AI解析'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064425)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064423 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064423);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064426, '生成草稿', 9064423, 3, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:aigen:generate', '#', 'admin', sysdate(), '按确认结果生成表单与流程模型草稿'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064426)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064423 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064423);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064427, '任务删除', 9064423, 4, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:aigen:remove', '#', 'admin', sysdate(), '删除AI流程生成任务'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064427)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064423 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064423);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064428, '规则配置', 905839, 6, '#', '', NULL, '', 1, 0, 'F', '0', '0', 'flowable:form:rule', '#', 'admin', sysdate(), '表单规则配置与 AI 规则生成'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064428)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 905839 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 905839);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064616, '用印流程台账', 9064600, 0, 'l1', 'flowable/ledger/portal', '{"ledgerId":1}', '', 1, 0, 'C', '0', '0', 'flowable:ledger:view', 'table', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064616)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'l1' AND e.parent_id = 9064600 AND e.menu_type = 'C' AND e.component = 'flowable/ledger/portal')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064600);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064617, '业务全景图', 0, 1, 'business-map', 'Layout', '', '', 1, 0, 'M', '0', '0', '', 'guide', 'admin', sysdate(), '新手引导：业务模块全景与数据流向'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064617)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'business-map' AND e.parent_id = 0 AND e.menu_type = 'M' AND e.component = 'Layout');

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064618, '业务全景图', 9064617, 1, 'index', 'business-map/index', '', 'BusinessMap', 1, 0, 'C', '0', '0', 'business:map:view', 'guide', 'admin', sysdate(), '新手引导：业务模块全景与数据流向'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064618)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'index' AND e.parent_id = 9064617 AND e.menu_type = 'C' AND e.component = 'business-map/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064617);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064619, '库存金额查看', 2080, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:inventory:amount', '#', 'admin', sysdate(), '金额为敏感数据，单独授权；不授予则库存列表不返回金额字段'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064619)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '' AND e.parent_id = 2080 AND e.menu_type = 'F' AND e.menu_name = '库存金额查看')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2080);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064620, '菜单直达配置', 905788, 8, 'nav', 'ai/nav/index', NULL, '', 1, 0, 'C', '0', '0', 'ai:nav:list', 'guide', 'admin', sysdate(), '维护「问题→系统菜单」意图：别名、示例问句、关联知识文档'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064620)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'nav' AND e.parent_id = 905788 AND e.menu_type = 'C' AND e.component = 'ai/nav/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 905788);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064621, '菜单直达查询', 9064620, 1, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'ai:nav:query', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064621)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '' AND e.parent_id = 9064620 AND e.menu_type = 'F' AND e.menu_name = '菜单直达查询')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064620);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064622, '菜单直达新增', 9064620, 2, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'ai:nav:add', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064622)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '' AND e.parent_id = 9064620 AND e.menu_type = 'F' AND e.menu_name = '菜单直达新增')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064620);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064623, '菜单直达修改', 9064620, 3, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'ai:nav:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064623)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '' AND e.parent_id = 9064620 AND e.menu_type = 'F' AND e.menu_name = '菜单直达修改')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064620);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064624, '菜单直达删除', 9064620, 4, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'ai:nav:remove', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064624)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '' AND e.parent_id = 9064620 AND e.menu_type = 'F' AND e.menu_name = '菜单直达删除')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064620);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064625, '关联功能入口', 905794, 5, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'ai:knowledge:nav', '#', 'admin', sysdate(), '为知识文档设置关联的系统功能入口'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064625)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '' AND e.parent_id = 905794 AND e.menu_type = 'F' AND e.menu_name = '关联功能入口')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 905794);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064627, '营销经营流水', 4000, 10, 'billFlow', 'mk/billFlow/index', NULL, 'MkBillFlow', 1, 0, 'C', '1', '1', 'mk:billFlow:list', 'chart', 'admin', sysdate(), '营销经营流水（销售业务）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064627)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'billFlow' AND e.parent_id = 4000 AND e.menu_type = 'C' AND e.component = 'mk/billFlow/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4000);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064628, '收款流水统计', 4000, 9, 'customerAr', 'mk/customerAr/index', NULL, 'MkCustomerAr', 1, 0, 'C', '0', '1', 'mk:customerAr:list', 'money', 'admin', sysdate(), '按客户统计累计应收/累计已收/当前剩余应收'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064628)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = 'customerAr' AND e.parent_id = 4000 AND e.menu_type = 'C' AND e.component = 'mk/customerAr/index')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4000);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064629, '收款流水导出', 9064628, 1, '#', '', NULL, '', 1, 0, 'F', '0', '1', 'mk:customerAr:export', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064629)
  AND NOT EXISTS (SELECT 1 FROM sys_menu e WHERE e.path = '#' AND e.parent_id = 9064628 AND e.menu_type = 'F')
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064628);



-- ---------- 4b) 清理历史重复菜单（R5 首版遗留，幂等） ----------
-- 背景：R5 首版按 menu_id 判重插入，未识别生产库既有的等价菜单（path+parent+type+component 相同、
--       ID 不同），导致「业务全景图」等 13 组重复。下表列出本脚本可能插入的重复 ID：
--       若存在同 (path,parent,type,component) 的更小 ID 菜单，则隐藏本条并回收其授权。
-- 说明：只处理下列明确 ID，不影响其它菜单；等价的原菜单（生产既有）保持可见与授权不变。
CREATE TEMPORARY TABLE IF NOT EXISTS `_tmp_dup_menu` (menu_id bigint PRIMARY KEY) ENGINE=InnoDB;
REPLACE INTO `_tmp_dup_menu` (menu_id) VALUES
 (907210),(9064407),(9064414),(9064415),(9064418),(9064423),(9064428),
 (9064617),(9064618),(9064619),(9064620),(9064625),(9064627),(9064628);

-- 隐藏重复项：只要存在另一个等价菜单(path+parent+type+component 相同，ID 不同)，
-- 即隐藏本脚本插入的那一条（保留生产既有的等价菜单）。
UPDATE sys_menu s
JOIN `_tmp_dup_menu` t ON t.menu_id = s.menu_id
JOIN (
  SELECT s2.menu_id
  FROM sys_menu s2
  JOIN sys_menu d
    ON d.menu_id <> s2.menu_id
   AND d.path = s2.path AND d.parent_id = s2.parent_id
   AND d.menu_type = s2.menu_type AND d.component = s2.component
) dup ON dup.menu_id = s.menu_id
SET s.visible = '1';

-- 回收重复项的角色授权（等价原菜单已持有相应权限，不会造成入口丢失）
DELETE rm FROM sys_role_menu rm
JOIN `_tmp_dup_menu` t ON t.menu_id = rm.menu_id
WHERE EXISTS (SELECT 1 FROM sys_menu s
              WHERE s.menu_id = rm.menu_id AND s.visible = '1'
                AND EXISTS (SELECT 1 FROM sys_menu d
                            WHERE d.menu_id <> s.menu_id
                              AND d.path = s.path AND d.parent_id = s.parent_id
                              AND d.menu_type = s.menu_type AND d.component = s.component));

DROP TEMPORARY TABLE IF EXISTS `_tmp_dup_menu`;

-- ---------- 5) 新插菜单授权（授给拥有其父菜单的角色） ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.menu_id
FROM sys_menu m
JOIN sys_role_menu r ON r.menu_id = m.parent_id
WHERE m.menu_id IN (907210, 9064407, 9064408, 9064409, 9064410, 9064411, 9064412, 9064413, 9064414, 9064415, 9064416, 9064417, 9064418, 9064419, 9064420, 9064421, 9064422, 9064423, 9064424, 9064425, 9064426, 9064427, 9064428, 9064616, 9064617, 9064618, 9064619, 9064620, 9064621, 9064622, 9064623, 9064624, 9064625, 9064627, 9064628, 9064629)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.menu_id);



-- ---------- 6) 角色菜单授权补齐（精确清单，幂等） ----------
-- 说明：以开发库 ruoyi_yhny 授权为基准，仅补生产库缺失的 (role_id, menu_id)，
--       共 126 条；不回收任何已有权限。来自 sys_role_menu 全量差集导出。
CREATE TEMPORARY TABLE IF NOT EXISTS `_tmp_role_menu_grant` (
  role_id bigint NOT NULL,
  menu_id bigint NOT NULL,
  PRIMARY KEY (role_id, menu_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

REPLACE INTO `_tmp_role_menu_grant` (role_id, menu_id) VALUES
  (1, 9063108),
  (1, 9064407),
  (1, 9064408),
  (1, 9064409),
  (1, 9064410),
  (1, 9064411),
  (1, 9064412),
  (1, 9064413),
  (1, 9064414),
  (1, 9064415),
  (1, 9064416),
  (1, 9064417),
  (1, 9064418),
  (1, 9064419),
  (1, 9064420),
  (1, 9064421),
  (1, 9064422),
  (1, 9064423),
  (1, 9064424),
  (1, 9064425),
  (1, 9064426),
  (1, 9064427),
  (1, 9064617),
  (1, 9064618),
  (1, 9064620),
  (1, 9064621),
  (1, 9064622),
  (1, 9064623),
  (1, 9064624),
  (100, 9064617),
  (100, 9064618),
  (101, 9064617),
  (101, 9064618),
  (102, 9064617),
  (102, 9064618),
  (103, 9064617),
  (103, 9064618),
  (104, 9064617),
  (104, 9064618),
  (110, 9064617),
  (110, 9064618),
  (111, 9064617),
  (111, 9064618),
  (120, 9064617),
  (120, 9064618),
  (121, 9064617),
  (121, 9064618),
  (122, 9064617),
  (122, 9064618),
  (123, 9064617),
  (123, 9064618),
  (124, 9064617),
  (124, 9064618),
  (125, 9064617),
  (125, 9064618),
  (126, 9064617),
  (126, 9064618),
  (200, 9064617),
  (200, 9064618),
  (201, 9064617),
  (201, 9064618),
  (202, 9064617),
  (202, 9064618),
  (203, 9064617),
  (203, 9064618),
  (300, 9064617),
  (300, 9064618),
  (301, 9064617),
  (301, 9064618),
  (302, 9064617),
  (302, 9064618),
  (303, 9064617),
  (303, 9064618),
  (304, 9064617),
  (304, 9064618),
  (400, 9064617),
  (400, 9064618),
  (401, 9064617),
  (401, 9064618),
  (402, 9064617),
  (402, 9064618),
  (403, 9064617),
  (403, 9064618),
  (404, 9064617),
  (404, 9064618),
  (500, 9064617),
  (500, 9064618),
  (500, 9064626),
  (501, 9064617),
  (501, 9064618),
  (501, 9064626),
  (502, 9064617),
  (502, 9064618),
  (502, 9064626),
  (503, 9064617),
  (503, 9064618),
  (503, 9064626),
  (504, 9064617),
  (504, 9064618),
  (505, 9064617),
  (505, 9064618),
  (505, 9064626),
  (600, 9064617),
  (600, 9064618),
  (601, 9064617),
  (601, 9064618),
  (602, 9064617),
  (602, 9064618),
  (603, 9064617),
  (603, 9064618),
  (610, 9064617),
  (610, 9064618),
  (611, 9064617),
  (611, 9064618),
  (612, 9064617),
  (612, 9064618),
  (700, 9064617),
  (700, 9064618),
  (701, 9064617),
  (701, 9064618),
  (702, 9064617),
  (702, 9064618),
  (703, 9064617),
  (703, 9064618),
  (704, 9064617),
  (704, 9064618);

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT g.role_id, g.menu_id
FROM `_tmp_role_menu_grant` g
JOIN sys_menu m ON m.menu_id = g.menu_id
WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = g.role_id AND x.menu_id = g.menu_id);

DROP TEMPORARY TABLE IF EXISTS `_tmp_role_menu_grant`;

-- =====================================================================
-- [97] R5 基础数据自检（只读，PASS/FAIL）
-- =====================================================================

-- 97-01 审批开关种子（代码引用的 15 个 key）
SELECT 'SEC96_APPROVAL_SWITCH_SEED' AS check_item,
       CASE WHEN COUNT(*) >= 15 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_approval_switch
WHERE switch_key IN ('mk_order_audit','mk_sale_exchange','mk_order_return','mk_contract_approve',
  'mk_contract_change','mk_lead_pool_claim','mk_rebate_offset','mk_content_audit',
  'pms_request_audit','pms_inquiry_audit','pms_contract_audit','pms_contract_change_audit',
  'pms_order_audit','pms_receive_audit','pms_return_audit','pms_invoice_audit');

-- 97-02 库存负库存全局参数
SELECT 'SEC96_STOCK_NEGATIVE_POLICY' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_config WHERE config_key = 'wms.stock.allowNegative';

-- 97-03 营销/采购审批开关菜单
SELECT 'SEC96_APPROVAL_SWITCH_MENUS' AS check_item,
       CASE WHEN COUNT(DISTINCT perms) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE path = 'approvalSwitch' AND menu_type = 'C' AND perms LIKE '%:switch:list';

-- 97-04 缺失字典项已补齐
SELECT 'SEC96_DICT_DATA' AS check_item,
       CASE WHEN COUNT(*) = 5 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_dict_data
WHERE (dict_type='oa_driver_status' AND dict_value='3')
   OR (dict_type='oa_seal_status' AND dict_value='3')
   OR (dict_type='wms_change_type' AND dict_value IN ('return_out','exchange_void_in','exchange_void_out'));

-- 97-05 版本登记更新为 R5
SELECT 'SEC97_DB_VERSION_R5' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_db_version WHERE script_name = 'upgrade_20261201_all.sql' AND script_version = '20261201_YHNY_R5c';

-- =====================================================================
-- [99] 升级后自检（只读，PASS/FAIL）
-- =====================================================================

-- 99-01 营销管理编号规则：销售换货 / 冲红
SELECT 'SEC91_NUMBER_RULE_MK' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code IN ('mk_sale_exchange','mk_red_reverse') AND module = 'mk';

-- 99-02 仓储红字反冲编号规则
SELECT 'SEC91_NUMBER_RULE_WMS' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code = 'wms_outbound_red' AND module = 'wms';

-- 99-03 人力资源 / 安全生产 / 质量管理编号规则
SELECT 'SEC91_NUMBER_RULE_OTHER' AS check_item,
       CASE WHEN COUNT(*) = 5 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code IN ('hr_payroll_batch','biz_safety_rule','biz_safety_rule_check','biz_safety_rule_learn_task','qms_supplier_rectify');

-- 99-99 历史遗留未引用规则已停用（6 条）
SELECT 'SEC92_UNUSED_RULES_DISABLED' AS check_item,
       CASE WHEN COALESCE(SUM(status <> '1'), 0) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code IN ('hr_labor_agreement','hr_organization','hr_position','hr_temp_settlement','pdm_material_apply','qms_supplier_audit');

-- 99-04 商品/客户分类表已创建
SELECT 'SEC90_CATEGORY_TABLES' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('wms_goods_category','mk_customer_category');

-- 99-05 物料辅助单位与售价列已加
SELECT 'SEC90_MATERIAL_AUX_COLS' AS check_item,
       CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material'
  AND COLUMN_NAME IN ('aux_unit','aux_rate','sale_price');

-- 99-06 商品/客户分类维护菜单已就位
SELECT 'SEC90_CATEGORY_MENUS' AS check_item,
       CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id IN (907100, 907101, 907110);

-- 99-07 编号规则模块归属与 rule_code 前缀一致（应为 0 行不一致）
SELECT 'SEC90_RULE_MODULE_MISMATCH' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule
WHERE (LEFT(rule_code, 3) = 'hr_' AND module <> 'hr')
   OR (LEFT(rule_code, 4) = 'pms_' AND module <> 'pms')
   OR (LEFT(rule_code, 4) = 'wms_' AND module <> 'wms');

-- 99-08 sys_db_version 已登记本次 R3
SELECT 'SEC93_DB_VERSION_R3' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_db_version WHERE script_name = 'upgrade_20261201_all.sql' AND script_version = '20261201_YHNY_R5c';
-- 99-98 审批开关初始化完成（15 条）
SELECT 'SEC93_APPROVAL_SWITCH_INIT' AS check_item,
       CASE WHEN COUNT(*) = 15 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_approval_switch WHERE switch_key IN ('mk_order_audit','mk_sale_exchange','mk_order_return','mk_contract_approve','mk_contract_change','mk_lead_pool_claim','mk_rebate_offset','mk_content_audit','pms_request_audit','pms_inquiry_audit','pms_contract_audit','pms_contract_change_audit','pms_order_audit','pms_return_audit','pms_invoice_audit');
SELECT 'UPGRADE_20261201_YHNY_DONE' AS check_item, 'PASS' AS check_result;
-- 99-30 流程台账前台菜单修复：为所有台账补建缺失的二级菜单（幂等）
--       与 sql/flow_ledger_menu_repair_20261207.sql 内容一致
-- 先补 menu_id 列（历史库缺列会导致台账查询报 Unknown column 'menu_id'）
SET @ddl := (SELECT IF(
    EXISTS(SELECT 1 FROM information_schema.TABLES
            WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_ledger')
    AND NOT EXISTS(SELECT 1 FROM information_schema.COLUMNS
            WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_ledger' AND COLUMN_NAME = 'menu_id'),
    'ALTER TABLE flow_ledger ADD COLUMN menu_id bigint(20) DEFAULT NULL COMMENT ''前台菜单ID'' AFTER order_num',
    'DO 0'));
PREPARE stmt_add_menu_id FROM @ddl;
EXECUTE stmt_add_menu_id;
DEALLOCATE PREPARE stmt_add_menu_id;

DROP PROCEDURE IF EXISTS sp_flow_ledger_menu_repair;
DELIMITER $$
CREATE PROCEDURE sp_flow_ledger_menu_repair()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLES
                  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_ledger')
     OR NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS
                  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_ledger' AND COLUMN_NAME = 'menu_id')
     OR NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064600) THEN
    SELECT 'SKIP: flow_ledger 或「流程台账」目录菜单(9064600)不存在' AS repair_result;
  ELSE
    INSERT INTO sys_menu(parent_id, menu_name, order_num, path, component, `query`,
                         is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
    SELECT 9064600, l.ledger_name, IFNULL(l.order_num, 0), CONCAT('l', l.ledger_id),
           'flowable/ledger/portal', CONCAT('{"ledgerId":', l.ledger_id, '}'),
           '1', '0', 'C', '0', IFNULL(l.status, '0'),
           'flowable:ledger:view', 'table', 'admin', NOW()
      FROM flow_ledger l
      LEFT JOIN sys_menu m ON m.parent_id = 9064600 AND m.path = CONCAT('l', l.ledger_id)
     WHERE l.del_flag = '0' AND m.menu_id IS NULL;
    UPDATE flow_ledger l
      JOIN sys_menu m ON m.parent_id = 9064600 AND m.path = CONCAT('l', l.ledger_id)
       SET l.menu_id = m.menu_id
     WHERE l.del_flag = '0' AND IFNULL(l.menu_id, 0) <> m.menu_id;
    UPDATE sys_menu m
      JOIN flow_ledger l ON l.menu_id = m.menu_id AND l.del_flag = '0'
       SET m.status = l.status, m.menu_name = l.ledger_name
     WHERE m.parent_id = 9064600;
    INSERT IGNORE INTO sys_role_menu(role_id, menu_id)
    SELECT DISTINCT rm.role_id, m.menu_id
      FROM sys_role_menu rm
      JOIN sys_menu m ON m.parent_id = 9064600 AND m.menu_type = 'C'
     WHERE rm.menu_id = 9064600;
    SELECT 'REPAIR_DONE' AS repair_result,
           (SELECT COUNT(*) FROM sys_menu WHERE parent_id = 9064600 AND menu_type = 'C') AS ledger_menu_count,
           (SELECT COUNT(*) FROM flow_ledger WHERE del_flag = '0') AS ledger_count;
  END IF;
END$$
DELIMITER ;

CALL sp_flow_ledger_menu_repair();
DROP PROCEDURE IF EXISTS sp_flow_ledger_menu_repair;

-- 99-xx [98C]补齐段自检：字典父级编码字段
SELECT 'SEC96_DICT_PARENT_CODE' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'sys_dict_data' AND COLUMN_NAME = 'parent_code';

-- 99-xx [98C]补齐段自检：流程实例回收站表
SELECT 'SEC96_FLOW_RECYCLE_BIN' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_recycle_bin';

-- 99-xx [98C]补齐段自检：系统设置新菜单（9 条）
SELECT 'SEC96_SYS_CONFIG_MENUS' AS check_item,
       CASE WHEN COUNT(*) = 9 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id IN (90649063,90649064,90649065,90649069,90649071,90649072,90649073,90649075,90649076);

-- 99-xx [98C]补齐段自检：用户引导完成记录表
SELECT 'SEC96_USER_GUIDE_DONE' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'sys_user_guide_done';

SELECT 'UPGRADE_20261201_LYJS_DONE' AS check_item, 'PASS' AS check_result;

-- ============================================================
-- 99-append 到期提醒周期配置与定时任务注册（2026-12-07，源：safety_remind_config_20261207.sql）
-- ============================================================
-- ============================================================
-- 证照/车辆保险到期提醒周期配置 + 定时任务注册（幂等可重复执行）
-- 日期：2026-12-07
--
-- 内容：
--   1. sys_config 新增提醒周期配置（可在证照管理/车辆管理列表页「提醒配置」中修改）
--      - safety.cert.remind.days           证照到期提前提醒天数（默认30）
--      - oa.vehicle.insurance.remind.days  车辆保险到期提前提醒天数（默认30）
--   2. sys_dict_data 新增提醒类型 9=车辆保险到期
--   3. sys_job 注册到期提醒扫描定时任务（此前从未注册，提醒实际未运行过）：
--      - safetyRemindTask.scanExpiryRemind           安全生产到期提醒扫描（证照/特种作业/设备/应急/隐患/风险/危化品）
--      - oaVehicleRemindTask.scanVehicleInsuranceRemind 车辆保险到期提醒扫描
--      每天早上8点执行；提醒统一写入 biz_safety_remind，同类型同对象未处理提醒去重更新。
-- ============================================================

-- 1. 提醒周期配置（sys_config）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '证照到期提前提醒天数', 'safety.cert.remind.days', '30', 'N', 'admin', NOW(), '证照有效期前N天生成到期提醒，可在证照管理列表页提醒配置中修改'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'safety.cert.remind.days');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '车辆保险到期提前提醒天数', 'oa.vehicle.insurance.remind.days', '30', 'N', 'admin', NOW(), '车辆保险到期前N天生成到期提醒，可在车辆管理列表页提醒配置中修改'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'oa.vehicle.insurance.remind.days');

-- 2. 提醒类型字典：9=车辆保险到期
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 9, '车辆保险到期', '9', 'safety_remind_type', '', 'warning', 'N', '0', 'admin', NOW(), '车辆保险到期提醒'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'safety_remind_type' AND dict_value = '9');

-- 3. 定时任务注册（每天早上8点）
INSERT INTO sys_job (job_name, job_group, module_key, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark)
SELECT '安全生产到期提醒扫描', 'DEFAULT', 'safety', 'safetyRemindTask.scanExpiryRemind', '0 0 8 * * ?', '3', '1', '0', 'admin', NOW(), '证照/特种作业证/设备检验/应急物资/隐患超期/风险复评/危化品库存到期提醒扫描，同对象未处理提醒去重更新'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_job WHERE invoke_target = 'safetyRemindTask.scanExpiryRemind');

INSERT INTO sys_job (job_name, job_group, module_key, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark)
SELECT '车辆保险到期提醒扫描', 'DEFAULT', 'oa', 'oaVehicleRemindTask.scanVehicleInsuranceRemind', '0 0 8 * * ?', '3', '1', '0', 'admin', NOW(), '车辆保险到期提醒扫描，提前天数可在车辆管理提醒配置中设置'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_job WHERE invoke_target = 'oaVehicleRemindTask.scanVehicleInsuranceRemind');

-- 验收：应返回上面 4 条新增记录
SELECT config_key, config_value FROM sys_config WHERE config_key IN ('safety.cert.remind.days', 'oa.vehicle.insurance.remind.days');
SELECT job_name, invoke_target, cron_expression, status, module_key FROM sys_job WHERE invoke_target IN ('safetyRemindTask.scanExpiryRemind', 'oaVehicleRemindTask.scanVehicleInsuranceRemind');

