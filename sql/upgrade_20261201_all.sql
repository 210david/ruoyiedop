-- =====================================================================
-- EDOP YLSP 生产库升级脚本（2026-12-01 合并版，增量）
-- 目标库：edop_ylsp（后端 82 / jar edop-ylsp-v10.jar / 前端 dist）
-- 前置  ：upgrade_20261124_all.sql 已执行（2026-11-24 生产基线）
-- 幂等  ：可重复执行，第二遍不新增任何数据、不报错，不删业务表
-- 用法  ：mysql -uroot -p --default-character-set=utf8mb4 edop_ylsp < upgrade_20261201_all.sql
--         或直接运行同目录 run_upgrade_20261201_all.bat（自动备份→执行→自检）
-- 组成  ：[90.30]~[90.80] 跨分支对齐补丁（排序规则/菜单结构/编号归属）
--         [91] 2026-12-01 结构收敛（33 表/13 表新列/2 索引/17 类字典/菜单权限）
--         [99] 升级后自检（PASS/FAIL）
-- 说明  ：不含开发库业务数据、测试数据、附件死链；日志表由程序自建
-- 注意  ：执行后必须重启后端（新增表/列 + 菜单缓存）
-- =====================================================================

SET NAMES utf8mb4;

-- 版本标识（升级脚本会校验此项，防止服务器上用了旧版 SQL）
SELECT 'SCRIPT_VERSION 20261201_YLSP_R8' AS script_version;

-- 全局保护：关闭外键检查，结束时恢复
SET @OLD_FOREIGN_KEY_CHECKS = @@FOREIGN_KEY_CHECKS;
SET FOREIGN_KEY_CHECKS = 0;

SET @cur_ai := (SELECT AUTO_INCREMENT FROM information_schema.TABLES
                 WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'sys_menu');
SET @ddl_ai := IF(@cur_ai IS NOT NULL AND @cur_ai < 9065000,
  'ALTER TABLE `sys_menu` AUTO_INCREMENT = 9065000', 'SELECT 1');
PREPARE stmt_ai FROM @ddl_ai; EXECUTE stmt_ai; DEALLOCATE PREPARE stmt_ai;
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

-- [91] 生产库结构与基础数据收敛（2026-12-01 打包新增，幂等）
-- 说明：以开发库 ruoyi_ylsp 为基准，补齐生产库缺失的 33 张业务表、
--       13 张既有表的新增列、2 个索引，以及食品批次追溯/商品分类等菜单与字典。
--       不含任何开发库业务数据、测试数据、附件死链；日志表(sys_oper_log 等)由程序自建，不纳入。
-- =====================================================================

-- ---------- [91.10] 缺失业务表（CREATE TABLE IF NOT EXISTS） ----------

CREATE TABLE IF NOT EXISTS `food_batch` (
  `batch_id` bigint NOT NULL AUTO_INCREMENT COMMENT '批次ID',
  `batch_code` varchar(64) COLLATE utf8mb4_general_ci NOT NULL COMMENT '内部批次号（规则引擎生成，禁手工修改）',
  `ext_batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '外部批次号（供应商批次等）',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `material_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码（冗余）',
  `source_type` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '6' COMMENT '批次来源（1采购入库 2生产完工 3拆批 4合批 5退货 6初始化）',
  `source_bill_type` varchar(30) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '来源单据类型',
  `source_bill_id` bigint DEFAULT NULL COMMENT '来源单据ID',
  `produce_date` date DEFAULT NULL COMMENT '生产日期',
  `receive_date` date DEFAULT NULL COMMENT '收货/入库日期',
  `shelf_life_days` int DEFAULT NULL COMMENT '保质期天数（固化）',
  `expire_date` date DEFAULT NULL COMMENT '到期日期（推算后固化）',
  `qty` decimal(18,2) NOT NULL DEFAULT '0.00' COMMENT '批次数量（冗余总量，按谱系/调整联动）',
  `qty_unit` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '数量单位',
  `batch_status` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '批次状态（0待检 1合格 2冻结 3报废）',
  `expire_status` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '效期状态（0正常 1临期 2过期）',
  `freeze_reason` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '冻结原因',
  `freeze_time` datetime DEFAULT NULL COMMENT '冻结时间',
  `del_flag` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`batch_id`),
  UNIQUE KEY `uk_batch_code` (`batch_code`),
  KEY `idx_batch_material` (`material_id`),
  KEY `idx_batch_status` (`batch_status`),
  KEY `idx_batch_expire` (`expire_date`),
  KEY `idx_batch_ext_code` (`ext_batch_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品批次主表';
CREATE TABLE IF NOT EXISTS `food_batch_adjust` (
  `adjust_id` bigint NOT NULL AUTO_INCREMENT COMMENT '调整单ID',
  `adjust_code` varchar(64) COLLATE utf8mb4_general_ci NOT NULL COMMENT '调整单号',
  `adjust_type` char(1) COLLATE utf8mb4_general_ci NOT NULL COMMENT '调整类型（1冻结 2解冻 3报废 4拆批 5合批 6召回 7效期调整）',
  `source_batch_id` bigint DEFAULT NULL COMMENT '主批次ID',
  `source_batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '主批次号',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID',
  `status` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '单据状态（0待执行 1已执行 2已取消）',
  `reason` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '调整原因',
  `execute_time` datetime DEFAULT NULL COMMENT '执行时间',
  `execute_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '执行人',
  `del_flag` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`adjust_id`),
  UNIQUE KEY `uk_adjust_code` (`adjust_code`),
  KEY `idx_adjust_batch` (`source_batch_id`),
  KEY `idx_adjust_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品批次调整主单';
CREATE TABLE IF NOT EXISTS `food_batch_adjust_item` (
  `item_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `adjust_id` bigint NOT NULL COMMENT '调整单ID',
  `source_batch_id` bigint DEFAULT NULL COMMENT '源批次ID',
  `source_batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '源批次号',
  `target_batch_id` bigint DEFAULT NULL COMMENT '目标批次ID（拆批/合批生成后回填）',
  `target_batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '目标批次号',
  `qty` decimal(18,2) DEFAULT '0.00' COMMENT '调整数量',
  `qty_unit` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '数量单位',
  `expire_action` char(1) COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '效期处理（1沿用源批次 2重新计算 3顺延）',
  `new_expire_date` date DEFAULT NULL COMMENT '新到期日期（效期调整时填写）',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`item_id`),
  KEY `idx_adjust_item_adjust` (`adjust_id`),
  KEY `idx_adjust_item_source` (`source_batch_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品批次调整明细';
CREATE TABLE IF NOT EXISTS `food_batch_genealogy` (
  `genealogy_id` bigint NOT NULL AUTO_INCREMENT COMMENT '谱系ID',
  `parent_batch_id` bigint NOT NULL COMMENT '父批次ID',
  `child_batch_id` bigint NOT NULL COMMENT '子批次ID',
  `relation_type` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '2' COMMENT '关系类型（1投入 2派生 3拆分 4合并 5退回）',
  `qty` decimal(18,2) DEFAULT '0.00' COMMENT '流转数量',
  `qty_unit` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '数量单位',
  `ref_bill_type` varchar(30) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联单据类型',
  `ref_bill_id` bigint DEFAULT NULL COMMENT '关联单据ID',
  `ref_bill_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联单据号',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`genealogy_id`),
  KEY `idx_genealogy_parent` (`parent_batch_id`),
  KEY `idx_genealogy_child` (`child_batch_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品批次谱系表';
CREATE TABLE IF NOT EXISTS `food_batch_reserve` (
  `reserve_id` bigint NOT NULL AUTO_INCREMENT COMMENT '预留ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `batch_id` bigint NOT NULL COMMENT '批次ID',
  `customer_name` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '客户名称',
  `order_bill_type` varchar(30) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单据类型（销售订单等）',
  `order_bill_id` bigint DEFAULT NULL COMMENT '单据ID',
  `order_bill_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单据号',
  `qty` decimal(18,2) NOT NULL DEFAULT '0.00' COMMENT '预留数量',
  `status` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '预留状态（0预留中 1已核销 2已释放）',
  `release_time` datetime DEFAULT NULL COMMENT '释放时间',
  `del_flag` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`reserve_id`),
  KEY `idx_reserve_batch` (`batch_id`),
  KEY `idx_reserve_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品批次预留表';
CREATE TABLE IF NOT EXISTS `food_batch_rule` (
  `rule_id` bigint NOT NULL AUTO_INCREMENT COMMENT '规则ID',
  `rule_name` varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '规则名称',
  `material_id` bigint NOT NULL DEFAULT '0' COMMENT '适用物料ID（0=默认规则）',
  `rule_pattern` varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '批次号模板（占位符组合）',
  `current_seq` bigint NOT NULL DEFAULT '0' COMMENT '当前流水号',
  `seq_date` varchar(10) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '流水日期（跨日自动重置）',
  `status` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '状态（0启用 1停用）',
  `del_flag` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`rule_id`),
  UNIQUE KEY `uk_batch_rule_material` (`material_id`),
  KEY `idx_batch_rule_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品批次号规则表';
CREATE TABLE IF NOT EXISTS `food_batch_status_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志ID',
  `batch_id` bigint NOT NULL COMMENT '批次ID',
  `batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '批次号',
  `from_status` char(1) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '迁移前状态',
  `to_status` char(1) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '迁移后状态',
  `operate_type` varchar(30) COLLATE utf8mb4_general_ci NOT NULL COMMENT '操作类型（QUALIFY/FREEZE/UNFREEZE/SCRAP/SPLIT/MERGE/RECALL/EXPIRE/CREATE）',
  `reason` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '原因',
  `ref_bill_type` varchar(30) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联单据类型',
  `ref_bill_id` bigint DEFAULT NULL COMMENT '关联单据ID',
  `operate_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '操作人',
  `operate_time` datetime DEFAULT NULL COMMENT '操作时间',
  PRIMARY KEY (`log_id`),
  KEY `idx_status_log_batch` (`batch_id`),
  KEY `idx_status_log_time` (`operate_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品批次状态日志表';
CREATE TABLE IF NOT EXISTS `food_batch_stock` (
  `bs_id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `warehouse_id` bigint NOT NULL COMMENT '仓库ID',
  `location_id` bigint NOT NULL COMMENT '库位ID',
  `batch_id` bigint NOT NULL COMMENT '批次ID',
  `qty` decimal(18,2) NOT NULL DEFAULT '0.00' COMMENT '批次库存量',
  `qty_locked` decimal(18,2) NOT NULL DEFAULT '0.00' COMMENT '锁定/预留量',
  `version` int NOT NULL DEFAULT '0' COMMENT '乐观锁版本',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  PRIMARY KEY (`bs_id`),
  UNIQUE KEY `uk_batch_stock` (`material_id`,`warehouse_id`,`location_id`,`batch_id`),
  KEY `idx_batch_stock_batch` (`batch_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品批次库存表';
CREATE TABLE IF NOT EXISTS `food_ccp_record` (
  `record_id` bigint NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `record_no` varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '记录编号(CCP+yyyyMMdd+4位)',
  `template_id` bigint NOT NULL COMMENT '模板ID',
  `ccp_name` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '控制点名称(快照)',
  `monitor_type` char(1) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '监控项类型(快照)',
  `route_id` bigint DEFAULT NULL COMMENT '工艺路线ID',
  `process_name` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '工序名称',
  `work_order_no` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '工单号',
  `wip_id` bigint DEFAULT NULL COMMENT '垛ID(food_wip)',
  `wip_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '垛号',
  `batch_id` bigint DEFAULT NULL COMMENT '批次ID(food_batch)',
  `batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '批次号',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID',
  `material_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码',
  `material_name` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料名称',
  `record_time` datetime NOT NULL COMMENT '记录时间',
  `temp_value` decimal(6,2) DEFAULT NULL COMMENT '温度(℃)',
  `humidity_value` decimal(6,2) DEFAULT NULL COMMENT '湿度(%)',
  `salt_rate` decimal(6,2) DEFAULT NULL COMMENT '盐量比例(%)',
  `mold_status` char(1) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '上霉状态(字典food_mold_status)',
  `monitor_value` decimal(10,2) DEFAULT NULL COMMENT '其他监控值',
  `limit_snapshot` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关键限值快照',
  `judge_result` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '判定结果(字典food_ccp_judge: 0合格1超限)',
  `over_note` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '偏差/超限说明',
  `corrective` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '纠正措施',
  `ncr_id` bigint DEFAULT NULL COMMENT '联动NCR ID(qms_ncr)',
  `ncr_no` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '联动NCR编号',
  `recorder` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '记录人',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`record_id`),
  UNIQUE KEY `uk_food_ccp_record_no` (`record_no`),
  KEY `idx_food_ccp_rec_tpl` (`template_id`),
  KEY `idx_food_ccp_rec_batch` (`batch_id`),
  KEY `idx_food_ccp_rec_time` (`record_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='HACCP CCP监控记录';
CREATE TABLE IF NOT EXISTS `food_ccp_template` (
  `template_id` bigint NOT NULL AUTO_INCREMENT COMMENT '模板ID',
  `template_name` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '模板名称',
  `route_id` bigint DEFAULT NULL COMMENT '工艺路线ID(mms_route)',
  `route_name` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '工艺路线名称',
  `process_name` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '工序名称',
  `ccp_name` varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '控制点名称',
  `monitor_type` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '1' COMMENT '监控项类型(字典food_ccp_monitor_type)',
  `limit_type` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '1' COMMENT '限值类型(字典food_ccp_limit_type)',
  `limit_min` decimal(10,2) DEFAULT NULL COMMENT '限值下限',
  `limit_max` decimal(10,2) DEFAULT NULL COMMENT '限值上限',
  `limit_value` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '枚举限值(如上霉状态字典值)',
  `unit` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单位',
  `monitor_freq` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '监控频率',
  `corrective_action` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '纠正措施',
  `status` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态(0正常1停用)',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`template_id`),
  KEY `idx_food_ccp_tpl_route` (`route_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='HACCP CCP控制点模板';
CREATE TABLE IF NOT EXISTS `food_expiry_policy` (
  `policy_id` bigint NOT NULL AUTO_INCREMENT COMMENT '策略ID',
  `policy_name` varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '策略名称',
  `material_id` bigint NOT NULL DEFAULT '0' COMMENT '适用物料ID（0=不限）',
  `material_type` varchar(20) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '' COMMENT '适用物料类别（空=不限，对应wms_material.material_type）',
  `warn_days` int NOT NULL DEFAULT '30' COMMENT '临期预警天数',
  `freeze_days` int DEFAULT '0' COMMENT '过期冻结天数（0=过期即冻结）',
  `min_ship_days` int DEFAULT '0' COMMENT '最小可发运剩余天数',
  `fefo_enabled` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '1' COMMENT '是否启用FEFO先进先出（0否 1是）',
  `status` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '状态（0启用 1停用）',
  `del_flag` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`policy_id`),
  KEY `idx_expiry_policy_material` (`material_id`),
  KEY `idx_expiry_policy_type` (`material_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品效期策略表';
CREATE TABLE IF NOT EXISTS `food_insp_cert` (
  `cert_id` bigint NOT NULL AUTO_INCREMENT COMMENT '附件ID',
  `task_id` bigint NOT NULL COMMENT '检验任务ID(qms_insp_task)',
  `task_no` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '检验任务编号',
  `batch_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '批次号',
  `cert_type` char(1) COLLATE utf8mb4_general_ci NOT NULL COMMENT '证件类型(字典food_cert_type)',
  `cert_no` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '证件编号',
  `file_name` varchar(255) COLLATE utf8mb4_general_ci NOT NULL COMMENT '文件名称',
  `file_url` varchar(500) COLLATE utf8mb4_general_ci NOT NULL COMMENT '文件地址',
  `upload_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '上传人',
  `upload_time` datetime DEFAULT NULL COMMENT '上传时间',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`cert_id`),
  KEY `idx_food_cert_task` (`task_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='检验索证索票附件';
CREATE TABLE IF NOT EXISTS `food_material_param` (
  `param_id` bigint NOT NULL AUTO_INCREMENT COMMENT '参数ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `material_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码',
  `material_name` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料名称',
  `yield_model` char(1) COLLATE utf8mb4_general_ci DEFAULT '2' COMMENT '配方模型(1产出率模型2配比配方)',
  `std_yield_rate` decimal(6,2) DEFAULT NULL COMMENT '基准产出率(%)',
  `yield_alarm_rate` decimal(6,2) DEFAULT NULL COMMENT '产出率告警下限(%)',
  `schedule_mode` char(1) COLLATE utf8mb4_general_ci DEFAULT '2' COMMENT '排产模式(1批次计划2离散日排产)',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`param_id`),
  UNIQUE KEY `uk_food_mat_param` (`material_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='物料食品行业参数';
CREATE TABLE IF NOT EXISTS `food_recall` (
  `recall_id` bigint NOT NULL AUTO_INCREMENT COMMENT '召回ID',
  `recall_code` varchar(64) COLLATE utf8mb4_general_ci NOT NULL COMMENT '召回单号',
  `trigger_batch_id` bigint NOT NULL COMMENT '触发批次ID',
  `trigger_batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '触发批次号',
  `recall_scope` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '3' COMMENT '召回范围（1正向 2反向 3双向）',
  `recall_reason` varchar(500) COLLATE utf8mb4_general_ci NOT NULL COMMENT '召回原因',
  `recall_level` char(1) COLLATE utf8mb4_general_ci DEFAULT '2' COMMENT '召回等级（1一般 2重要 3紧急）',
  `affected_count` int DEFAULT '0' COMMENT '圈批数量',
  `status` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '状态（0待执行 1已执行 2已取消）',
  `execute_time` datetime DEFAULT NULL COMMENT '执行时间',
  `execute_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '执行人',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`recall_id`),
  KEY `idx_recall_trigger` (`trigger_batch_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品批次召回单';
CREATE TABLE IF NOT EXISTS `food_recall_batch` (
  `rb_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `recall_id` bigint NOT NULL COMMENT '召回ID',
  `batch_id` bigint NOT NULL COMMENT '批次ID',
  `batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '批次号',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID',
  `depth` int DEFAULT '0' COMMENT '谱系深度（0=触发批次本身）',
  `relation_path` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关系路径说明',
  `prev_status` char(1) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '冻结前批次状态',
  `frozen_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '是否本次冻结（1是 0执行前已是冻结）',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (`rb_id`),
  KEY `idx_rb_recall` (`recall_id`),
  KEY `idx_rb_batch` (`batch_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品召回圈批明细';
CREATE TABLE IF NOT EXISTS `food_wip` (
  `wip_id` bigint NOT NULL AUTO_INCREMENT COMMENT '垛ID',
  `wip_no` varchar(64) COLLATE utf8mb4_general_ci NOT NULL COMMENT '垛号',
  `work_order_id` bigint DEFAULT NULL COMMENT '工单ID',
  `work_order_no` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '工单号',
  `route_id` bigint DEFAULT NULL COMMENT '工艺路线ID',
  `batch_id` bigint DEFAULT NULL COMMENT '关联批次ID(food_batch)',
  `batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联批次号',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `material_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码',
  `material_name` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料名称',
  `qty` decimal(18,2) DEFAULT '0.00' COMMENT '在制数量',
  `qty_unit` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单位(字典wms_unit)',
  `wip_location` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '柜位/垛位',
  `current_step_seq` int DEFAULT '0' COMMENT '当前工序序号',
  `current_process_name` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '当前工序名称',
  `step_start_time` datetime DEFAULT NULL COMMENT '入柜/进入当前工序时间',
  `plan_step_end` datetime DEFAULT NULL COMMENT '预计出柜时间',
  `wip_status` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态(0在制1已完成9已关闭)',
  `finish_time` datetime DEFAULT NULL COMMENT '完成时间',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`wip_id`),
  UNIQUE KEY `uk_food_wip_no` (`wip_no`),
  KEY `idx_food_wip_wo` (`work_order_id`),
  KEY `idx_food_wip_batch` (`batch_id`),
  KEY `idx_food_wip_material` (`material_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品在制品台账(垛/批维度)';
CREATE TABLE IF NOT EXISTS `food_wip_env` (
  `env_id` bigint NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `wip_id` bigint NOT NULL COMMENT '垛ID',
  `wip_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '垛号',
  `step_seq` int DEFAULT '0' COMMENT '工序序号',
  `process_name` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '工序名称',
  `record_time` datetime NOT NULL COMMENT '记录时间',
  `temp` decimal(6,2) DEFAULT NULL COMMENT '温度(℃)',
  `humidity` decimal(6,2) DEFAULT NULL COMMENT '湿度(%)',
  `mold_status` char(1) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '上霉状态(字典food_mold_status)',
  `recorder` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '记录人',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`env_id`),
  KEY `idx_food_wip_env_wip` (`wip_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='在制品温湿度上霉记录';
CREATE TABLE IF NOT EXISTS `food_wip_transfer` (
  `transfer_id` bigint NOT NULL AUTO_INCREMENT COMMENT '转移ID',
  `transfer_no` varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '转移单号',
  `work_order_id` bigint DEFAULT NULL COMMENT '工单ID',
  `work_order_no` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '工单号',
  `wip_id` bigint NOT NULL COMMENT '垛ID',
  `wip_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '垛号',
  `batch_id` bigint DEFAULT NULL COMMENT '批次ID',
  `batch_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '批次号',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID',
  `material_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码',
  `material_name` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料名称',
  `from_step_seq` int DEFAULT '0' COMMENT '转出工序序号',
  `from_process_name` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '转出工序名称',
  `to_step_seq` int DEFAULT '0' COMMENT '转入工序序号',
  `to_process_name` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '转入工序名称',
  `transfer_qty` decimal(18,2) NOT NULL COMMENT '转移数量',
  `loss_qty` decimal(18,2) DEFAULT '0.00' COMMENT '本次损耗数量',
  `loss_rate` decimal(6,2) DEFAULT NULL COMMENT '损耗率(%)',
  `loss_type` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '损耗类型(字典food_loss_type)',
  `std_days` decimal(6,1) DEFAULT NULL COMMENT '转入工序标准时长(天)快照',
  `plan_step_end` datetime DEFAULT NULL COMMENT '预计出柜时间(按标准时长推算)',
  `transfer_time` datetime DEFAULT NULL COMMENT '转移时间',
  `transfer_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '转移人',
  `move_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '联动移库单号(wms_move_order)',
  `status` char(1) COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '状态(1已转移)',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`transfer_id`),
  UNIQUE KEY `uk_food_wip_transfer_no` (`transfer_no`),
  KEY `idx_food_wip_tr_wip` (`wip_id`),
  KEY `idx_food_wip_tr_wo` (`work_order_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='食品工序转移单';
CREATE TABLE IF NOT EXISTS `mk_bid_archive` (
  `bid_id` bigint NOT NULL AUTO_INCREMENT COMMENT '投标ID',
  `bid_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '投标编号',
  `bid_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '投标项目名称',
  `tender_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '招标编号',
  `tender_org` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '招标机构',
  `customer_id` bigint DEFAULT NULL COMMENT '客户ID',
  `customer_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '客户名称',
  `bid_date` date DEFAULT NULL COMMENT '投标日期',
  `open_date` date DEFAULT NULL COMMENT '开标日期',
  `bid_amount` decimal(14,2) DEFAULT '0.00' COMMENT '投标金额',
  `deposit` decimal(14,2) DEFAULT '0.00' COMMENT '保证金',
  `bid_status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0编制 1已投标 2中标 3未中标 4废标）',
  `win_amount` decimal(14,2) DEFAULT NULL COMMENT '中标金额',
  `contract_id` bigint DEFAULT NULL COMMENT '关联合同ID',
  `contract_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联合同编号',
  `result_date` date DEFAULT NULL COMMENT '结果日期',
  `attachment` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '投标附件',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`bid_id`),
  UNIQUE KEY `uk_bid_no` (`bid_no`),
  KEY `idx_bid_customer` (`customer_id`),
  KEY `idx_bid_status` (`bid_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='招投标档案';
CREATE TABLE IF NOT EXISTS `mk_bid_item` (
  `item_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `bid_id` bigint NOT NULL COMMENT '投标ID',
  `line_no` int DEFAULT '0' COMMENT '行号',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID',
  `material_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码',
  `product_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '品名',
  `product_spec` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单位',
  `quantity` int DEFAULT '1' COMMENT '数量',
  `unit_price` decimal(14,2) DEFAULT '0.00' COMMENT '单价',
  `subtotal` decimal(14,2) DEFAULT '0.00' COMMENT '小计',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`item_id`),
  KEY `idx_bid_item_bid` (`bid_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='投标明细';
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

-- ---------- [91.20] 既有表缺失列 ----------

SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer' AND COLUMN_NAME = 'category_id');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_customer` ADD COLUMN `category_id` bigint DEFAULT NULL COMMENT ''客户分类ID''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'material_id');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_order_return_item` ADD COLUMN `material_id` bigint DEFAULT NULL COMMENT ''物料ID''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'stock_in_qty');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_order_return_item` ADD COLUMN `stock_in_qty` decimal(14,2) DEFAULT ''0.00'' COMMENT ''已入库数量''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'source_type');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `source_type` varchar(20) COLLATE utf8mb4_general_ci NOT NULL DEFAULT ''order'' COMMENT ''来源类型：order订单 exchange换货''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'source_no');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `source_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''来源业务单号''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'receivable_amount');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `receivable_amount` decimal(14,2) NOT NULL DEFAULT ''0.00'' COMMENT ''应收金额''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'return_amount');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `return_amount` decimal(14,2) NOT NULL DEFAULT ''0.00'' COMMENT ''退货金额''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'exchange_diff_amount');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `exchange_diff_amount` decimal(14,2) NOT NULL DEFAULT ''0.00'' COMMENT ''换货差额''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'settle_direction');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `settle_direction` char(1) COLLATE utf8mb4_general_ci NOT NULL DEFAULT ''1'' COMMENT ''结算方向：1收款 2退款''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_policy' AND COLUMN_NAME = 'price_locked');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_price_policy` ADD COLUMN `price_locked` char(1) COLLATE utf8mb4_general_ci DEFAULT ''0'' COMMENT ''价格锁定''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_shipment_detail' AND COLUMN_NAME = 'batch_no');
SET @s := IF(@c = 0, 'ALTER TABLE `mk_shipment_detail` ADD COLUMN `batch_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''发货批次号（出库自动携带）''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mms_return_detail' AND COLUMN_NAME = 'batch_no');
SET @s := IF(@c = 0, 'ALTER TABLE `mms_return_detail` ADD COLUMN `batch_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''批次号（须与领料批次一致）''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order' AND COLUMN_NAME = 'red_flag');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_inbound_order` ADD COLUMN `red_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT ''0'' COMMENT ''冲红标识（0正常 1红字反冲）''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order' AND COLUMN_NAME = 'red_ref_no');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_inbound_order` ADD COLUMN `red_ref_no` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''红冲关联单号''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order_detail' AND COLUMN_NAME = 'batch_id');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_inbound_order_detail` ADD COLUMN `batch_id` bigint DEFAULT NULL COMMENT ''批次ID（food_batch）''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order_detail' AND COLUMN_NAME = 'ext_batch_no');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_inbound_order_detail` ADD COLUMN `ext_batch_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''外部批次号（供应商批次）''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'goods_category_id');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_material` ADD COLUMN `goods_category_id` bigint DEFAULT NULL COMMENT ''商品分类ID''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND COLUMN_NAME = 'from_warehouse_id');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_move_order` ADD COLUMN `from_warehouse_id` bigint DEFAULT NULL COMMENT ''源仓库ID''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND COLUMN_NAME = 'to_warehouse_id');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_move_order` ADD COLUMN `to_warehouse_id` bigint DEFAULT NULL COMMENT ''目标仓库ID''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_flag');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT ''0'' COMMENT ''冲红标识（0正常 1红字反冲）''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_ref_no');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_ref_no` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''红冲关联单号''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'batch_id');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `batch_id` bigint DEFAULT NULL COMMENT ''批次ID（food_batch）''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'fefo_batch_no');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `fefo_batch_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''FEFO推荐批次号''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'change_reason');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `change_reason` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''换批原因（与FEFO推荐不一致时必填）''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'material_code');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `material_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''商品编码冗余''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'material_name');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `material_name` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''商品名称冗余''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'spec_model');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `spec_model` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''规格型号冗余''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'unit');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `unit` varchar(32) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''计量单位冗余''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'enable_location');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_warehouse` ADD COLUMN `enable_location` tinyint(1) NOT NULL DEFAULT ''0'' COMMENT ''是否启用库位管理：0仓库级 1库位级''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'allow_negative');
SET @s := IF(@c = 0, 'ALTER TABLE `wms_warehouse` ADD COLUMN `allow_negative` char(1) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT ''负库存策略：1允许 0不允许 空跟随全局''', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;

-- ---------- [91.30] 既有表缺失索引 ----------

SET @i := (SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND INDEX_NAME = 'idx_move_from_wh');
SET @s := IF(@i = 0, 'ALTER TABLE `wms_move_order` ADD INDEX `idx_move_from_wh` (`from_warehouse_id`)', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;
SET @i := (SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND INDEX_NAME = 'idx_move_to_wh');
SET @s := IF(@i = 0, 'ALTER TABLE `wms_move_order` ADD INDEX `idx_move_to_wh` (`to_warehouse_id`)', 'DO 0');
PREPARE stmt91 FROM @s; EXECUTE stmt91; DEALLOCATE PREPARE stmt91;

-- ---------- [91.40] 字典类型与字典数据（食品牌照/批次/调整/召回/CCP 等） ----------

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '调整单状态', 'food_adjust_status', '0', 'admin', '2026-11-25 11:10:01', '批次调整单状态' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_adjust_status');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '批次调整类型', 'food_adjust_type', '0', 'admin', '2026-11-25 11:10:01', '批次调整单类型' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_adjust_type');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '批次状态', 'food_batch_status', '0', 'admin', '2026-11-25 11:10:01', '食品批次状态' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_batch_status');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT 'CCP判定结果', 'food_ccp_judge', '0', 'admin', '2026-11-25 11:10:44', 'CCP记录判定结果' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_ccp_judge');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT 'CCP限值类型', 'food_ccp_limit_type', '0', 'admin', '2026-11-25 11:10:44', '关键限值校验方式' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_ccp_limit_type');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT 'CCP监控项类型', 'food_ccp_monitor_type', '0', 'admin', '2026-11-25 11:10:44', 'HACCP关键控制点监控项类型' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_ccp_monitor_type');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '检验索证类型', 'food_cert_type', '0', 'admin', '2026-11-25 11:10:44', '索证索票附件证件类型' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_cert_type');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '效期状态', 'food_expire_status', '0', 'admin', '2026-11-25 11:10:01', '食品批次效期状态' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_expire_status');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '损耗类型', 'food_loss_type', '0', 'admin', '2026-11-25 11:12:27', '食品生产损耗类型' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_loss_type');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '上霉状态', 'food_mold_status', '0', 'admin', '2026-11-25 11:12:27', '干腌火腿上霉状态' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_mold_status');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '批次谱系关系', 'food_relation_type', '0', 'admin', '2026-11-25 11:10:01', '批次谱系关系类型' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_relation_type');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '批次预留状态', 'food_reserve_status', '0', 'admin', '2026-11-25 11:10:01', '批次预留状态' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_reserve_status');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '排产模式', 'food_schedule_mode', '0', 'admin', '2026-11-25 11:12:27', '按物料/产线配置的排产模式' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_schedule_mode');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '批次来源', 'food_source_type', '0', 'admin', '2026-11-25 11:10:01', '食品批次来源类型' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_source_type');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '在制状态', 'food_wip_status', '0', 'admin', '2026-11-25 11:12:27', '在制品台账状态' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_wip_status');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '配方模型', 'food_yield_model', '0', 'admin', '2026-11-25 11:12:27', '产出率模型/配比配方双模型' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'food_yield_model');
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '库存变动类型', 'wms_change_type', '0', 'admin', '2026-07-13 23:44:02', '库存变动类型字典' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'wms_change_type');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '待执行', '0', 'food_adjust_status', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_status' AND dict_value = '0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '已执行', '1', 'food_adjust_status', '', 'success', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_status' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '已取消', '2', 'food_adjust_status', '', 'info', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_status' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '冻结', '1', 'food_adjust_type', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_type' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '解冻', '2', 'food_adjust_type', '', 'success', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_type' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '报废', '3', 'food_adjust_type', '', 'danger', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_type' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 4, '拆批', '4', 'food_adjust_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_type' AND dict_value = '4');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 5, '合批', '5', 'food_adjust_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_type' AND dict_value = '5');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 6, '召回', '6', 'food_adjust_type', '', 'danger', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_type' AND dict_value = '6');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 7, '效期调整', '7', 'food_adjust_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_adjust_type' AND dict_value = '7');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '待检', '0', 'food_batch_status', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_batch_status' AND dict_value = '0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '合格', '1', 'food_batch_status', '', 'success', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_batch_status' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '冻结', '2', 'food_batch_status', '', 'danger', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_batch_status' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 4, '报废', '3', 'food_batch_status', '', 'info', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_batch_status' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '合格', '0', 'food_ccp_judge', '', 'success', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_judge' AND dict_value = '0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '超限', '1', 'food_ccp_judge', '', 'danger', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_judge' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '区间', '1', 'food_ccp_limit_type', '', 'primary', 'N', '0', 'admin', '2026-11-25 11:10:44', '下限~上限' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_limit_type' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '不小于', '2', 'food_ccp_limit_type', '', 'primary', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_limit_type' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '不大于', '3', 'food_ccp_limit_type', '', 'primary', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_limit_type' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 4, '枚举', '4', 'food_ccp_limit_type', '', 'info', 'N', '0', 'admin', '2026-11-25 11:10:44', '限定字典值' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_limit_type' AND dict_value = '4');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '温度', '1', 'food_ccp_monitor_type', '', 'primary', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_monitor_type' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '湿度', '2', 'food_ccp_monitor_type', '', 'primary', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_monitor_type' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '盐量比例', '3', 'food_ccp_monitor_type', '', 'primary', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_monitor_type' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 4, '上霉状态', '4', 'food_ccp_monitor_type', '', 'primary', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_monitor_type' AND dict_value = '4');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 5, '其他', '5', 'food_ccp_monitor_type', '', 'info', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_ccp_monitor_type' AND dict_value = '5');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '动物检疫合格证明', '1', 'food_cert_type', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:10:44', '采购鲜腿等原料索证' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_cert_type' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '检验报告', '2', 'food_cert_type', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:10:44', '供应商出厂检验报告' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_cert_type' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '其他', '3', 'food_cert_type', '', 'info', 'N', '0', 'admin', '2026-11-25 11:10:44', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_cert_type' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '正常', '0', 'food_expire_status', '', 'success', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_expire_status' AND dict_value = '0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '临期', '1', 'food_expire_status', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_expire_status' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '过期', '2', 'food_expire_status', '', 'danger', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_expire_status' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '修割损耗', '1', 'food_loss_type', '', 'info', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_loss_type' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '盐渍损耗', '2', 'food_loss_type', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_loss_type' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '发酵失重', '3', 'food_loss_type', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_loss_type' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 4, '其他损耗', '4', 'food_loss_type', '', 'info', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_loss_type' AND dict_value = '4');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '未上霉', '0', 'food_mold_status', '', 'info', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_mold_status' AND dict_value = '0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '上霉初期', '1', 'food_mold_status', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_mold_status' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '上霉良好', '2', 'food_mold_status', '', 'success', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_mold_status' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 4, '上霉不足', '3', 'food_mold_status', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_mold_status' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 5, '上霉过重', '4', 'food_mold_status', '', 'danger', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_mold_status' AND dict_value = '4');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '投入', '1', 'food_relation_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_relation_type' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '派生', '2', 'food_relation_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_relation_type' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '拆分', '3', 'food_relation_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_relation_type' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 4, '合并', '4', 'food_relation_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_relation_type' AND dict_value = '4');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 5, '退回', '5', 'food_relation_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_relation_type' AND dict_value = '5');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '预留中', '0', 'food_reserve_status', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_reserve_status' AND dict_value = '0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '已核销', '1', 'food_reserve_status', '', 'success', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_reserve_status' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '已释放', '2', 'food_reserve_status', '', 'info', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_reserve_status' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '批次计划模式', '1', 'food_schedule_mode', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_schedule_mode' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '离散日排产', '2', 'food_schedule_mode', '', 'info', 'Y', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_schedule_mode' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '采购入库', '1', 'food_source_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_source_type' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '生产完工', '2', 'food_source_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_source_type' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '拆批', '3', 'food_source_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_source_type' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 4, '合批', '4', 'food_source_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_source_type' AND dict_value = '4');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 5, '退货', '5', 'food_source_type', '', '', 'N', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_source_type' AND dict_value = '5');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 6, '初始化', '6', 'food_source_type', '', '', 'Y', '0', 'admin', '2026-11-25 11:10:01', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_source_type' AND dict_value = '6');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '在制', '0', 'food_wip_status', '', 'warning', 'Y', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_wip_status' AND dict_value = '0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '已完成', '1', 'food_wip_status', '', 'success', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_wip_status' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '已关闭', '9', 'food_wip_status', '', 'info', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_wip_status' AND dict_value = '9');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '产出率模型', '1', 'food_yield_model', '', 'warning', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_yield_model' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '配比配方', '2', 'food_yield_model', '', 'info', 'N', '0', 'admin', '2026-11-25 11:12:27', NULL FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'food_yield_model' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 1, '入库', '0', 'wms_change_type', '', 'success', 'Y', '0', 'admin', '2026-07-13 23:44:02', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = '0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 2, '出库', '1', 'wms_change_type', '', 'danger', 'N', '0', 'admin', '2026-07-13 23:44:02', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 3, '移库入', '2', 'wms_change_type', '', 'primary', 'N', '0', 'admin', '2026-07-13 23:44:02', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 4, '移库出', '3', 'wms_change_type', '', 'warning', 'N', '0', 'admin', '2026-07-13 23:44:02', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 5, '盘盈', '4', 'wms_change_type', '', 'success', 'N', '0', 'admin', '2026-07-13 23:44:02', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = '4');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 6, '盘亏', '5', 'wms_change_type', '', 'danger', 'N', '0', 'admin', '2026-07-13 23:44:02', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = '5');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 7, '锁定', '6', 'wms_change_type', '', 'info', 'N', '0', 'admin', '2026-07-13 23:44:02', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = '6');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 8, '解锁', '7', 'wms_change_type', '', 'info', 'N', '0', 'admin', '2026-07-13 23:44:02', '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = '7');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 16, '采购退货出库', 'return_out', 'wms_change_type', NULL, 'danger', 'N', '0', 'admin', '2026-11-30 23:17:47', '采购退货一键出库流水' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'return_out');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 17, '换货作废回补', 'exchange_void_in', 'wms_change_type', NULL, 'success', 'N', '0', 'admin', '2026-11-30 23:17:47', '换货单作废：回补换发出库' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_in');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) SELECT 18, '换货作废扣回', 'exchange_void_out', 'wms_change_type', NULL, 'danger', 'N', '0', 'admin', '2026-11-30 23:17:47', '换货单作废：扣回换回入库' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_out');

-- ---------- [91.50] 食品批次追溯模块菜单（37 项，存在即跳过） ----------

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 906210, '批次管理', 2000, 8, 'batch', '', '', '', 1, 0, 'M', '0', '0', '', 'component', 'admin', sysdate(), '食品行业批次效期管理' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 906210);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 906211, '批次台账', 906210, 1, 'ledger', 'food/batch/index', '', 'M906211', 1, 0, 'C', '0', '0', 'food:batch:list', 'list', 'admin', sysdate(), '批次台账与效期状态' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 906211);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 906212, '批次操作', 906210, 2, 'adjust', 'food/adjust/index', '', '', 1, 0, 'C', '0', '0', 'food:adjust:list', 'edit', 'admin', sysdate(), '批次调整单：冻结/解冻/报废/拆批/合批/召回/效期调整' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 906212);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 906213, '批次规则', 906210, 3, 'rule', 'food/rule/index', '', 'M906213', 1, 0, 'C', '0', '0', 'food:rule:list', 'number', 'admin', sysdate(), '批次号生成规则配置' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 906213);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 906214, '效期策略', 906210, 4, 'expiryPolicy', 'food/expiryPolicy/index', '', '', 1, 0, 'C', '0', '0', 'food:policy:list', 'time', 'admin', sysdate(), '效期预警/冻结/FEFO策略配置' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 906214);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062111, '批次查询', 906211, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:batch:query', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062111);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062112, '批次新增', 906211, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:batch:add', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062112);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062113, '批次修改', 906211, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:batch:edit', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062113);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062114, '批次删除', 906211, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:batch:remove', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062114);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062115, '冻结解冻', 906211, 5, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:batch:freeze', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062115);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062116, '批次报废', 906211, 6, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:batch:scrap', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062116);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062117, '合格判定', 906211, 7, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:batch:qualify', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062117);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062118, '批次导出', 906211, 8, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:batch:export', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062118);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062121, '调整查询', 906212, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:adjust:query', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062121);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062122, '调整新增', 906212, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:adjust:add', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062122);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062123, '调整执行', 906212, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:adjust:execute', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062123);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062124, '调整取消', 906212, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:adjust:cancel', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062124);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062125, '调整删除', 906212, 5, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:adjust:remove', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062125);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062131, '规则查询', 906213, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:rule:query', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062131);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062132, '规则新增', 906213, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:rule:add', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062132);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062133, '规则修改', 906213, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:rule:edit', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062133);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062134, '规则删除', 906213, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:rule:remove', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062134);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062141, '策略查询', 906214, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:policy:query', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062141);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062142, '策略新增', 906214, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:policy:add', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062142);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062143, '策略修改', 906214, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:policy:edit', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062143);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062144, '策略删除', 906214, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:policy:remove', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062144);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062190, 'CCP电子台账', 4727, 4, 'ccp', 'food/ccp/index', '', '', 1, 0, 'C', '0', '0', 'food:ccp:list', 'form', 'admin', sysdate(), 'HACCP关键控制点电子记录：关键限值校验、超限联动不合格品控制、按时段导出应对验厂' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062190);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062191, '台账查询', 9062190, 1, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:ccp:query', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062191);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062192, '台账录入', 9062190, 2, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:ccp:add', '#', 'admin', sysdate(), '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062192);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062193, '台账导出', 9062190, 3, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:ccp:export', '#', 'admin', sysdate(), '按时段导出CCP记录应对验厂' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062193);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9062194, '模板配置', 9062190, 4, '#', '', '', '', 1, 0, 'F', '0', '0', 'food:ccp:template', '#', 'admin', sysdate(), '维护CCP控制点模板（关键限值/监控频率/纠正措施）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9062194);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9064659, '召回隔离', 906210, 5, 'recall', 'food/recall/index', NULL, '', 1, 0, 'C', '0', '0', 'food:recall:list', 'warning', 'admin', sysdate(), 'P0批次三：一键按谱系圈批冻结' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064659);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9064660, '召回查询', 9064659, 1, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'food:recall:query', '#', 'admin', sysdate(), '召回隔离按钮' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064660);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9064661, '召回新增', 9064659, 2, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'food:recall:add', '#', 'admin', sysdate(), '召回隔离按钮' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064661);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9064662, '召回执行', 9064659, 3, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'food:recall:execute', '#', 'admin', sysdate(), '召回隔离按钮' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064662);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9064663, '召回取消', 9064659, 4, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'food:recall:cancel', '#', 'admin', sysdate(), '召回隔离按钮' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064663);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark) SELECT 9064664, '召回导出', 9064659, 5, '', NULL, NULL, '', 1, 0, 'F', '0', '0', 'food:recall:export', '#', 'admin', sysdate(), '召回隔离按钮' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064664);

-- 食品模块授权：仅授超级管理员（与开发库一致）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (906210,906211,906212,906213,906214,9062111,9062112,9062113,9062114,9062115,9062116,9062117,9062118,9062121,9062122,9062123,9062124,9062125,9062131,9062132,9062133,9062134,9062141,9062142,9062143,9062144,9062190,9062191,9062192,9062193,9062194,9064659,9064660,9064661,9064662,9064663,9064664)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);

-- ---------- [91.60] 业务全景图（已有则沿用现有菜单ID，缺失则补建 M 目录 + C 子菜单） ----------

-- 1) 完全没有业务全景图时，补建 M 目录（预置 9064656）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064656, '业务全景图', 0, 1, 'business-map', 'Layout', '', '', 1, 0, 'M', '0', '0', '', 'guide', 'admin', sysdate(), '新手引导：业务模块全景与数据流向'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path IN ('business-map','/business-map') AND parent_id = 0 AND menu_type IN ('C','M'))
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064656);

-- 2) 定位现有 M 目录（无论原ID是多少），并补挂 C 子菜单
SET @map_m := (SELECT menu_id FROM sys_menu WHERE path IN ('business-map','/business-map') AND parent_id = 0 AND menu_type = 'M' ORDER BY menu_id LIMIT 1);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064657, '业务全景图', @map_m, 1, 'index', 'business-map/index', '', 'BusinessMap', 1, 0, 'C', '0', '0', 'business:map:view', 'guide', 'admin', sysdate(), '业务模块全景与数据流向页面'
FROM DUAL WHERE @map_m IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE parent_id = @map_m AND component = 'business-map/index')
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064657);

-- 3) 授权：本次补建/补挂的菜单授给全部角色
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id FROM sys_role r
JOIN sys_menu m ON (m.menu_id IN (9064656, 9064657)
                 OR (m.parent_id = IFNULL(@map_m, -1) AND m.component = 'business-map/index'))
WHERE r.del_flag = '0'
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.menu_id);

-- ---------- [91.70] 新功能权限对齐（菜单 perms 与后端权限串一致） ----------

UPDATE sys_menu SET perms = 'mk:billFlow:list' WHERE menu_id = 907160 AND perms <> 'mk:billFlow:list';
UPDATE sys_menu SET perms = 'mk:customerAr:list' WHERE menu_id = 907310 AND perms <> 'mk:customerAr:list';

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907123, '客户商品价格新增', 907120, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:add', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907123)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907120);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907124, '客户商品价格查询', 907120, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:query', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907124)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907120);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907125, '客户商品价格授权', 907120, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:auth', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907125)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907120);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907311, '收款流水导出', 907310, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerAr:export', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907311)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907310);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907312, '账单冲红', 907160, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:billReverse:do', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907312)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907160);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907313, '换货提交', 907132, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:exchange:submit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907313)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907132);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907314, '换货审批', 907132, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:exchange:approve', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907314)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907132);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907315, '销售订单冲红', 4100, 9, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:order:red', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907315)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4100);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907316, '采购订单冲红', 4434, 9, '', '', '', '', 1, 0, 'F', '0', '0', 'pms:order:red', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907316)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4434);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907317, '销售退货新增', 4158, 9, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:returnOrder:add', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907317)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 4158);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907318, '审批开关修改', 9064626, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:switch:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907318)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064626);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907319, '审批开关修改', 907211, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'pms:switch:edit', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907319)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907211);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907320, '订单查询', 907132, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:order:list', '#', 'admin', sysdate(), ''
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907320)
  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907132);

-- 按钮授权：授给拥有其父菜单的角色 + 超级管理员
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907123 FROM sys_role_menu r
WHERE r.menu_id = 907120 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907123)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907123);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907123 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907123)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907123);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907124 FROM sys_role_menu r
WHERE r.menu_id = 907120 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907124)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907124);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907124 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907124)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907124);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907125 FROM sys_role_menu r
WHERE r.menu_id = 907120 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907125)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907125);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907125 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907125)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907125);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907311 FROM sys_role_menu r
WHERE r.menu_id = 907310 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907311)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907311);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907311 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907311)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907311);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907312 FROM sys_role_menu r
WHERE r.menu_id = 907160 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907312)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907312);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907312 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907312)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907312);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907313 FROM sys_role_menu r
WHERE r.menu_id = 907132 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907313)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907313);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907313 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907313)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907313);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907314 FROM sys_role_menu r
WHERE r.menu_id = 907132 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907314)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907314);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907314 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907314)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907314);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907315 FROM sys_role_menu r
WHERE r.menu_id = 4100 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907315)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907315);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907315 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907315)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907315);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907316 FROM sys_role_menu r
WHERE r.menu_id = 4434 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907316)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907316);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907316 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907316)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907316);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907317 FROM sys_role_menu r
WHERE r.menu_id = 4158 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907317)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907317);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907317 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907317)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907317);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907318 FROM sys_role_menu r
WHERE r.menu_id = 9064626 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907318)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907318);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907318 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907318)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907318);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907319 FROM sys_role_menu r
WHERE r.menu_id = 907211 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907319)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907319);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907319 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907319)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907319);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 907320 FROM sys_role_menu r
WHERE r.menu_id = 907132 AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907320)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = 907320);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907320 FROM DUAL WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907320)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = 907320);

SELECT 'SEC91_SCHEMA_MENU_PATCH_APPLIED' AS patch_result;

-- ---------- [91.80] 系统参数收敛（负库存/食品索证/AI/新手引导） ----------

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '库存政策-允许负库存', 'wms.stock.allowNegative', '0', 'N', 'admin', sysdate(), '1=允许负库存（库存不足扣成负数，先出库后补货），0=不允许（严格校验拦截）；仓库表 allow_negative 可按仓库覆盖'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'wms.stock.allowNegative');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '检验索证索票放行前置开关', 'food.insp.cert.required', 'true', 'Y', 'admin', sysdate(), '开启后来料检验(IQC)判定放行前必须上传必传证件附件'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'food.insp.cert.required');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '检验必传证件类型', 'food.insp.cert.required.types', '1,2', 'Y', 'admin', sysdate(), '必传证件类型，逗号分隔，取字典food_cert_type'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'food.insp.cert.required.types');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '表单规则AI生成开关', 'ai.feature.flowable.form_rules', 'true', 'Y', 'admin', sysdate(), '自然语言生成表单规则（设计态，结果需人工确认）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'ai.feature.flowable.form_rules');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '新手上路-全局开关', 'sys.onboard.enabled', 'true', 'Y', 'admin', sysdate(), 'true=全员显示；false=全平台关闭（管理员统一关闭后，用户个人开关不生效）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'sys.onboard.enabled');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT 'AI导航开关', 'ai.nav.enabled', 'true', 'Y', 'admin', sysdate(), 'AI问答后是否在答案下方显示可点击的系统功能入口'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'ai.nav.enabled');

-- ---------- [91.90] 同步DWX调整：移库菜单名称 + 缺失编号规则 ----------

-- 移库菜单名称对齐 DWX：移库管理 -> 移库/调拨管理
UPDATE sys_menu SET menu_name = '移库/调拨管理' WHERE menu_id = 2100 AND menu_name <> '移库/调拨管理';

-- 考勤类编号规则归属修正：补卡/外出/出差属于考勤(HR)，不应出现在营销管理(module=mk)规则列表
UPDATE mk_number_rule SET module = 'hr' WHERE rule_code IN ('hr_business_trip','hr_clock_repair','hr_outing') AND module <> 'hr';

-- 销售换货/冲红/红字反冲/采购合同/合同变更/考勤类编号规则（代码已调用，按标准库补齐）
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, auto_enabled, remark) SELECT 'hr_business_trip', 'hr', '出差单号', 'CC', 'yyyyMMdd', '1', 4, 1, 1, '', NULL, NULL, '0', '0', '1', '同步自标准库补齐' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'hr_business_trip');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, auto_enabled, remark) SELECT 'hr_clock_repair', 'hr', '补卡单号', 'BK', 'yyyyMMdd', '1', 4, 1, 1, '', NULL, NULL, '0', '0', '1', '同步自标准库补齐' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'hr_clock_repair');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, auto_enabled, remark) SELECT 'hr_outing', 'hr', '外出单号', 'WC', 'yyyyMMdd', '1', 4, 1, 1, '', NULL, NULL, '0', '0', '1', '同步自标准库补齐' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'hr_outing');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, auto_enabled, remark) SELECT 'mk_red_reverse', 'mk', '冲红单号', 'R', 'yyyyMMdd', '1', 4, 1, 1, '-', NULL, NULL, '0', '0', '1', '单据冲红（负数反向单）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'mk_red_reverse');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, auto_enabled, remark) SELECT 'mk_sale_exchange', 'mk', '销售换货单号', 'XSH', 'yyyyMMdd', '1', 4, 1, 1, '-', NULL, NULL, '0', '0', '1', '销售换货单号（换出出库+换入入库）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'mk_sale_exchange');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, auto_enabled, remark) SELECT 'pms_contract', 'mk', '采购合同编号', 'HT', 'yyyyMMdd', '1', 5, 1, 1, '', NULL, NULL, '0', '0', '1', '同步自标准库补齐' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'pms_contract');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, auto_enabled, remark) SELECT 'pms_contract_change', 'mk', '合同变更编号', 'BG', 'yyyyMMdd', '1', 4, 1, 1, '', NULL, NULL, '0', '0', '1', '同步自标准库补齐' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'pms_contract_change');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, auto_enabled, remark) SELECT 'wms_outbound_red', 'wms', '红字反冲出库单号规则', 'HC', 'yyyyMMdd', '1', 4, 1, 1, '', NULL, NULL, '0', '0', '1', '销售开单冲红专用（红字反冲）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'wms_outbound_red');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, auto_enabled, remark) SELECT 'hr_payroll_batch', 'hr', '薪资发放批次号规则', 'XC', 'yyyyMM', '2', 3, 1, 1, '', NULL, NULL, '0', '0', '1', '薪资发放批次号（按月重置）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'hr_payroll_batch');



-- =====================================================================
-- [92] 清理历史遗留的未引用编号规则（统一停用，不物理删除）
-- 依据：全代码字面量扫描，以下 rule_code 在 YLSP 代码中无任何引用
-- 处理：status 置为 '1'（停用），不再参与单号生成；如需恢复改回 '0'
-- =====================================================================
UPDATE mk_number_rule SET status = '1'
 WHERE status <> '1'
   AND rule_code IN ('hr_labor_agreement','hr_organization','hr_position','hr_temp_settlement','pdm_material_apply');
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
-- [99] 2026-12-01 收敛自检（只读，PASS/FAIL）
-- =====================================================================
-- 92-1 缺失业务表 33 张
SELECT 'SEC91_TABLES_33' AS check_item, CASE WHEN COUNT(*) = 33 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME IN ('food_batch','food_batch_adjust','food_batch_adjust_item','food_batch_genealogy','food_batch_reserve','food_batch_rule','food_batch_status_log','food_batch_stock','food_ccp_record','food_ccp_template','food_expiry_policy','food_insp_cert','food_material_param','food_recall','food_recall_batch','food_wip','food_wip_env','food_wip_transfer','mk_bid_archive','mk_bid_item','mk_bill_reverse','mk_customer_price','mk_customer_price_log','mk_price_role_auth','mk_sale_exchange','mk_sale_exchange_approve_log','mk_sale_exchange_item','mk_sale_return','mk_sale_return_item','mk_supplier_ap','pms_payment_plan','pms_payment_record','sys_approval_switch');

-- 92-2 食品批次 18 张表
SELECT 'SEC91_FOOD_TABLES_18' AS check_item, CASE WHEN COUNT(*) = 18 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME IN ('food_batch','food_batch_adjust','food_batch_adjust_item','food_batch_genealogy','food_batch_reserve','food_batch_rule','food_batch_status_log','food_batch_stock','food_ccp_record','food_ccp_template','food_expiry_policy','food_insp_cert','food_material_param','food_recall','food_recall_batch','food_wip','food_wip_env','food_wip_transfer');

-- 92-3 营销/采购/审批开关新表
SELECT 'SEC91_MK_PMS_TABLES' AS check_item, CASE WHEN COUNT(*) = 15 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME IN ('mk_bid_archive','mk_bid_item','mk_bill_reverse','mk_customer_price','mk_customer_price_log','mk_price_role_auth','mk_sale_exchange','mk_sale_exchange_approve_log','mk_sale_exchange_item','mk_sale_return','mk_sale_return_item','mk_supplier_ap','pms_payment_plan','pms_payment_record','sys_approval_switch');

-- 92-4 关键新增列
SELECT 'SEC91_KEY_COLUMNS' AS check_item, CASE WHEN COUNT(*) = 10 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND ((TABLE_NAME='mk_customer' AND COLUMN_NAME='category_id') OR (TABLE_NAME='wms_material' AND COLUMN_NAME='goods_category_id') OR (TABLE_NAME='wms_warehouse' AND COLUMN_NAME IN ('enable_location','allow_negative')) OR (TABLE_NAME='wms_inbound_order' AND COLUMN_NAME IN ('red_flag','red_ref_no')) OR (TABLE_NAME='wms_outbound_order' AND COLUMN_NAME IN ('red_flag','red_ref_no')) OR (TABLE_NAME='mk_payment_plan' AND COLUMN_NAME IN ('source_type','source_no')));

-- 92-5 出库明细冗余列
SELECT 'SEC91_OUTBOUND_DETAIL_COLS' AS check_item, CASE WHEN COUNT(*) = 7 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME IN ('batch_id','fefo_batch_no','change_reason','material_code','material_name','spec_model','unit');

-- 92-6 付款计划来源列
SELECT 'SEC91_PAYMENT_PLAN_COLS' AS check_item, CASE WHEN COUNT(*) = 6 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME IN ('source_type','source_no','receivable_amount','return_amount','exchange_diff_amount','settle_direction');

-- 92-7 移库仓库列 + 索引
SELECT 'SEC91_MOVE_WAREHOUSE_COLS' AS check_item, CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND COLUMN_NAME IN ('from_warehouse_id','to_warehouse_id');

SELECT 'SEC91_MOVE_WAREHOUSE_IDX' AS check_item, CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND INDEX_NAME IN ('idx_move_from_wh','idx_move_to_wh');

-- 92-8 食品模块字典类型 17 个
SELECT 'SEC91_DICT_TYPES_17' AS check_item, CASE WHEN COUNT(*) = 17 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_dict_type WHERE dict_type IN ('food_adjust_status','food_adjust_type','food_batch_status','food_ccp_judge','food_ccp_limit_type','food_ccp_monitor_type','food_cert_type','food_expire_status','food_loss_type','food_mold_status','food_relation_type','food_reserve_status','food_schedule_mode','food_source_type','food_wip_status','food_yield_model','wms_change_type');

-- 92-9 食品模块菜单 37 项
SELECT 'SEC91_FOOD_MENUS_37' AS check_item, CASE WHEN COUNT(*) = 37 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_menu WHERE menu_id IN (906210,906211,906212,906213,906214,9062111,9062112,9062113,9062114,9062115,9062116,9062117,9062118,9062121,9062122,9062123,9062124,9062125,9062131,9062132,9062133,9062134,9062141,9062142,9062143,9062144,9062190,9062191,9062192,9062193,9062194,9064659,9064660,9064661,9064662,9064663,9064664);

-- 92-10 业务全景图：按页面组件识别（兼容生产已有菜单的不同ID）
SELECT 'SEC91_BUSINESS_MAP' AS check_item, CASE WHEN EXISTS (SELECT 1 FROM sys_menu WHERE component = 'business-map/index' AND status = '0') THEN 'PASS' ELSE 'FAIL' END AS check_result;

-- 92-11 新增按钮菜单 13 项
SELECT 'SEC91_BUTTON_MENUS_13' AS check_item, CASE WHEN COUNT(*) = 13 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_menu WHERE menu_id IN (907123,907124,907125,907311,907312,907313,907314,907315,907316,907317,907318,907319,907320);

-- 92-12 流水菜单权限与后端一致
SELECT 'SEC91_BILLFLOW_PERM' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_menu WHERE menu_id = 907160 AND perms = 'mk:billFlow:list';

SELECT 'SEC91_CUSTOMERAR_PERM' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_menu WHERE menu_id = 907310 AND perms = 'mk:customerAr:list';

-- 92-13 系统参数（负库存/食品索证/AI/新手引导）
SELECT 'SEC91_SYS_CONFIG_6' AS check_item, CASE WHEN COUNT(*) = 6 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_config WHERE config_key IN ('wms.stock.allowNegative','food.insp.cert.required','food.insp.cert.required.types','ai.feature.flowable.form_rules','sys.onboard.enabled','ai.nav.enabled');

-- 92-14 移库菜单名称（对齐DWX）
SELECT 'SEC91_MOVE_MENU_NAME' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_menu WHERE menu_id = 2100 AND menu_name = '移库/调拨管理';

-- 92-15 新增编号规则 9 条（销售换货/冲红/红字反冲/采购合同/合同变更/补卡/外出/出差/薪资批次）
SELECT 'SEC91_NUMBER_RULES_9' AS check_item, CASE WHEN COUNT(*) = 9 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('hr_business_trip','hr_clock_repair','hr_outing','hr_payroll_batch','mk_red_reverse','mk_sale_exchange','pms_contract','pms_contract_change','wms_outbound_red');

-- 92-16 考勤类编号规则归属校验（应为 hr，不出现在营销列表）
SELECT 'SEC91_HR_RULES_MODULE' AS check_item, CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('hr_business_trip','hr_clock_repair','hr_outing') AND module = 'hr';

-- 99-99 历史遗留未引用规则已停用（5 条）
SELECT 'SEC92_UNUSED_RULES_DISABLED' AS check_item,
       CASE WHEN COALESCE(SUM(status <> '1'), 0) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code IN ('hr_labor_agreement','hr_organization','hr_position','hr_temp_settlement','pdm_material_apply');
-- 99-98 审批开关初始化完成（15 条）
SELECT 'SEC93_APPROVAL_SWITCH_INIT' AS check_item,
       CASE WHEN COUNT(*) = 15 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_approval_switch WHERE switch_key IN ('mk_order_audit','mk_sale_exchange','mk_order_return','mk_contract_approve','mk_contract_change','mk_lead_pool_claim','mk_rebate_offset','mk_content_audit','pms_request_audit','pms_inquiry_audit','pms_contract_audit','pms_contract_change_audit','pms_order_audit','pms_return_audit','pms_invoice_audit');
SELECT 'UPGRADE_20261201_YLSP_DONE' AS check_item, 'PASS' AS check_result;

-- 恢复外键检查
SET FOREIGN_KEY_CHECKS = @OLD_FOREIGN_KEY_CHECKS;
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

