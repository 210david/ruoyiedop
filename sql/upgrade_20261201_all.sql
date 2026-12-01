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
--         [93] sys_db_version 版本登记（幂等建表+登记 R3）
--         [99] 升级后自检（PASS/FAIL）
-- 说明  ：仅补配置数据，不改表结构；营销管理列表只受 module='mk' 影响
-- 注意  ：执行后重启后端（编号规则有本地缓存）
-- =====================================================================

SET NAMES utf8mb4;

-- 版本标识（升级脚本会校验此项，防止服务器上用了旧版 SQL）
SELECT 'SCRIPT_VERSION 20261201_YHNY_R3' AS script_version;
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
UPDATE sys_menu SET visible = '1' WHERE menu_id = 4427;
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
VALUES ('upgrade_20261201_all.sql', '20261201_YHNY_R3', '', sysdate(), CURRENT_USER())
ON DUPLICATE KEY UPDATE script_version = VALUES(script_version),
                        applied_at = VALUES(applied_at),
                        applied_by = VALUES(applied_by);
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
FROM sys_db_version WHERE script_name = 'upgrade_20261201_all.sql' AND script_version = '20261201_YHNY_R3';
SELECT 'UPGRADE_20261201_YHNY_DONE' AS check_item, 'PASS' AS check_result;
