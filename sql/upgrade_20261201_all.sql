-- =====================================================================
-- EDOP DWX 生产库升级脚本（2026-12-01 合并版）
-- 目标库：edop_dwx
-- 前置  ：upgrade_20261124_all.sql 已执行（2026-11-24 生产基线）
-- 幂等  ：可重复执行，第二遍不新增任何数据、不报错
-- 用法  ：mysql -uroot -p --default-character-set=utf8mb4 edop_dwx < upgrade_20261201_all.sql
--         或直接运行同目录 run_upgrade_20261201_dwx.bat（自动备份→执行→自检）
-- 组成  ：[01]~[45] 为 2026-11-25 以来的增量脚本（已去掉全部 USE 语句）
--         [90] 为生产基线差异的手写补齐补丁
--         [99] 为升级后自检（PASS/FAIL）
-- 注意  ：执行后必须重启后端（新增表/列 + 菜单缓存）
-- =====================================================================

SET NAMES utf8mb4;

-- 版本标识（升级脚本会校验此项，防止服务器上用了旧版 SQL）
SELECT 'SCRIPT_VERSION 20261201_R12' AS script_version;

-- =====================================================================
-- [00] 前置补列（后续脚本依赖，必须先执行）
-- =====================================================================
-- mk_payment_plan：换货结算来源字段 + 索引
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'source_type');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE mk_payment_plan ADD COLUMN source_type varchar(20) NOT NULL DEFAULT ''order'' COMMENT ''来源类型：order订单 exchange换货'' AFTER overdue_flag',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'source_no');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE mk_payment_plan ADD COLUMN source_no varchar(64) DEFAULT NULL COMMENT ''来源业务单号'' AFTER source_type',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'settle_direction');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE mk_payment_plan ADD COLUMN settle_direction char(1) NOT NULL DEFAULT ''1'' COMMENT ''结算方向：1收款 2退款'' AFTER source_no',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @idx_exists = (SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND INDEX_NAME = 'idx_mk_payment_plan_source');
SET @ddl = IF(@idx_exists = 0,
    'ALTER TABLE mk_payment_plan ADD INDEX idx_mk_payment_plan_source (source_type, source_no)',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- =====================================================================
-- [01] upgrade_20261125_dwx_phase1_category_price.sql
-- =====================================================================
-- ============================================================
-- 滇味鲜数字化运营平台系统改造 - 阶段1：基础数据
-- 内容：
--   1. 商品分类树表 wms_goods_category（销售视角分类，前台维护）
--   2. 客户分类树表 mk_customer_category（区域市场分类，前台维护）
--   3. wms_material 增加 goods_category_id（商品分类，成品使用）
--   4. mk_customer 增加 category_id（客户分类）
--   5. 客户商品价格表 mk_customer_price（客户×商品默认价，方案B）
--   6. 客户商品价格变更日志表 mk_customer_price_log
-- 说明：全部语句幂等（存在即跳过），可重复执行。
-- ============================================================

-- 1. 商品分类树表
CREATE TABLE IF NOT EXISTS wms_goods_category (
    category_id    BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '商品分类ID',
    parent_id      BIGINT        DEFAULT 0                COMMENT '父分类ID（0=根）',
    category_name  VARCHAR(100)  NOT NULL                 COMMENT '分类名称',
    order_num      INT           DEFAULT 0                COMMENT '显示顺序',
    status         CHAR(1)       DEFAULT '0'              COMMENT '状态（0正常 1停用）',
    del_flag       CHAR(1)       DEFAULT '0'              COMMENT '删除标志（0存在 2删除）',
    create_by      VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time    DATETIME                               COMMENT '创建时间',
    update_by      VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time    DATETIME                               COMMENT '更新时间',
    remark         VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (category_id),
    KEY idx_goods_cat_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='商品分类树（销售视角，成品分类）';

-- 2. 客户分类树表
CREATE TABLE IF NOT EXISTS mk_customer_category (
    category_id    BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '客户分类ID',
    parent_id      BIGINT        DEFAULT 0                COMMENT '父分类ID（0=根）',
    category_name  VARCHAR(100)  NOT NULL                 COMMENT '分类名称（如：曲靖市场/超市市场）',
    order_num      INT           DEFAULT 0                COMMENT '显示顺序',
    status         CHAR(1)       DEFAULT '0'              COMMENT '状态（0正常 1停用）',
    del_flag       CHAR(1)       DEFAULT '0'              COMMENT '删除标志（0存在 2删除）',
    create_by      VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time    DATETIME                               COMMENT '创建时间',
    update_by      VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time    DATETIME                               COMMENT '更新时间',
    remark         VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (category_id),
    KEY idx_cust_cat_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户分类树（区域市场分类）';

-- 3. 物料表增加商品分类字段
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'goods_category_id');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE wms_material ADD COLUMN goods_category_id BIGINT NULL COMMENT ''商品分类ID（wms_goods_category，成品使用）'' AFTER material_type',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @idx_exists = (SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND INDEX_NAME = 'idx_material_goods_cat');
SET @ddl = IF(@idx_exists = 0,
    'ALTER TABLE wms_material ADD INDEX idx_material_goods_cat (goods_category_id)',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 4. 客户表增加分类字段
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer' AND COLUMN_NAME = 'category_id');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE mk_customer ADD COLUMN category_id BIGINT NULL COMMENT ''客户分类ID（mk_customer_category）'' AFTER customer_type',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @idx_exists = (SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer' AND INDEX_NAME = 'idx_customer_category');
SET @ddl = IF(@idx_exists = 0,
    'ALTER TABLE mk_customer ADD INDEX idx_customer_category (category_id)',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 5. 客户商品价格表（方案B：下单带出默认价，改价回写）
CREATE TABLE IF NOT EXISTS mk_customer_price (
    price_id        BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '价格ID',
    customer_id     BIGINT         NOT NULL                 COMMENT '客户ID（mk_customer）',
    material_id     BIGINT         NOT NULL                 COMMENT '物料ID（wms_material，成品）',
    default_price   DECIMAL(14,2)  NOT NULL DEFAULT 0       COMMENT '默认单价',
    effective_date  DATE                                    COMMENT '生效日期',
    price_locked    CHAR(1)        DEFAULT '0'              COMMENT '价格锁定（0未锁 1锁定，锁定后改价不回写）',
    status          CHAR(1)        DEFAULT '0'              COMMENT '状态（0正常 1停用）',
    del_flag        CHAR(1)        DEFAULT '0'              COMMENT '删除标志（0存在 2删除）',
    create_by       VARCHAR(64)    DEFAULT ''               COMMENT '创建者',
    create_time     DATETIME                                COMMENT '创建时间',
    update_by       VARCHAR(64)    DEFAULT ''               COMMENT '更新者',
    update_time     DATETIME                                COMMENT '更新时间',
    remark          VARCHAR(500)                            COMMENT '备注',
    PRIMARY KEY (price_id),
    UNIQUE KEY uk_customer_material (customer_id, material_id),
    KEY idx_price_customer (customer_id),
    KEY idx_price_material (material_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户商品价格表（客户×商品默认价）';

-- 6. 价格变更日志表（谁/何时/原价→新价/来源单据）
CREATE TABLE IF NOT EXISTS mk_customer_price_log (
    log_id        BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '日志ID',
    price_id      BIGINT                                  COMMENT '价格ID',
    customer_id   BIGINT         NOT NULL                 COMMENT '客户ID',
    material_id   BIGINT         NOT NULL                 COMMENT '物料ID',
    old_price     DECIMAL(14,2)                           COMMENT '变更前价格',
    new_price     DECIMAL(14,2)  NOT NULL                 COMMENT '变更后价格',
    change_type   VARCHAR(20)    DEFAULT 'manual'         COMMENT '变更类型（manual手工维护 order_writeback单据回写）',
    order_no      VARCHAR(32)                             COMMENT '来源单据编号（回写时记录）',
    create_by     VARCHAR(64)    DEFAULT ''               COMMENT '操作人',
    create_time   DATETIME                                COMMENT '操作时间',
    PRIMARY KEY (log_id),
    KEY idx_price_log_cust (customer_id, material_id),
    KEY idx_price_log_time (create_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户商品价格变更日志';

-- 7. 初始化分类树根节点（幂等）
INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, create_by, create_time, remark)
SELECT 0, '全部商品', 0, '0', 'admin', NOW(), '商品分类根节点'
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id = 0 AND category_name = '全部商品' AND del_flag = '0');

INSERT INTO mk_customer_category (parent_id, category_name, order_num, status, create_by, create_time, remark)
SELECT 0, '全部客户', 0, '0', 'admin', NOW(), '客户分类根节点'
WHERE NOT EXISTS (SELECT 1 FROM mk_customer_category WHERE parent_id = 0 AND category_name = '全部客户' AND del_flag = '0');

SELECT '阶段1基础数据升级完成' AS result;

-- =====================================================================
-- [02] upgrade_20261125_dwx_phase2_menus.sql
-- =====================================================================
-- ============================================================
-- 滇味鲜系统改造 - 阶段2：前台菜单
-- 1. WMS基础数据下：商品管理（查询视图）、商品分类维护
-- 2. MK营销管理下：客户分类维护
-- 说明：菜单ID使用空闲段 907100 起；幂等（存在即跳过）。
-- ============================================================

-- 商品管理（销售视角查询视图，只读）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907100, '商品管理', 2001, 4, 'goodsView', 'wms/goodsView/index', '', 'WmsGoodsView', 1, 0, 'C', '0', '0', 'wms:material:list', 'shopping', 'admin', sysdate(), '商品管理查询视图（左商品分类树+右明细，数据源=物料成品）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907100);

-- 商品分类维护（前台）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907101, '商品分类维护', 2001, 5, 'goodsCategory', 'wms/goodsCategory/index', '', 'WmsGoodsCategory', 1, 0, 'C', '0', '0', 'wms:goodsCategory:list', 'tree-table', 'admin', sysdate(), '商品分类树前台维护（引用保护）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907101);

-- 商品分类按钮权限
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907102, '分类查询', 907101, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:query', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907102);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907103, '分类新增', 907101, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:add', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907103);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907104, '分类修改', 907101, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:edit', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907104);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907105, '分类删除', 907101, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:goodsCategory:remove', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907105);

-- 客户分类维护（前台，挂在营销管理目录 4000 下）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907110, '客户分类维护', 4000, 40, 'customerCategory', 'mk/customerCategory/index', '', 'MkCustomerCategory', 1, 0, 'C', '0', '0', 'mk:customerCategory:list', 'tree', 'admin', sysdate(), '客户分类树前台维护（区域市场分类，引用保护）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907110);

-- 客户分类按钮权限
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907111, '分类查询', 907110, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:query', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907111);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907112, '分类新增', 907110, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:add', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907112);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907113, '分类修改', 907110, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:edit', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907113);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907114, '分类删除', 907110, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerCategory:remove', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907114);

-- 给admin角色分配全部新菜单
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (907100,907101,907102,907103,907104,907105,907110,907111,907112,907113,907114)
AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);

SELECT '阶段2菜单SQL完成' AS result;

-- 客户商品价格菜单（营销管理下）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907120, '客户商品价格', 4000, 41, 'customerPrice', 'mk/customerPrice/index', '', 'MkCustomerPrice', 1, 0, 'C', '0', '0', 'mk:customerPrice:list', 'money', 'admin', sysdate(), '客户×商品默认价维护（方案B自动回写）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907120);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907121, '价格修改', 907120, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:edit', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907121);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907122, '价格删除', 907120, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:remove', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907122);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (907120,907121,907122)
AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);

-- 销售开单菜单（营销管理下，置于订单管理之前，order_num=1 并顺延）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907130, '销售开单', 4000, 1, 'saleBilling', 'mk/saleBilling/index', '', 'MkSaleBilling', 1, 0, 'C', '0', '0', 'mk:order:add', 'log-out', 'admin', sysdate(), '销售开单快速模式（开单即出库+打印销货清单）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907130);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id = 907130
AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);

-- 退货/换货/进货菜单
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907131, '退货开单', 4000, 2, 'saleReturnBilling', 'mk/saleReturnBilling/index', '', 'MkSaleReturnBilling', 1, 0, 'C', '0', '0', 'mk:order:add', 'log-in', 'admin', sysdate(), '销售退货一步式（录单即入库）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907131);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907132, '换货开单', 4000, 3, 'saleExchangeBilling', 'mk/saleExchangeBilling/index', '', 'MkSaleExchangeBilling', 1, 0, 'C', '0', '0', 'mk:order:add', 'swap', 'admin', sysdate(), '销售换货一步式（换出出库+换入入库）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907132);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907133, '进货开单', 4197, 1, 'purchaseBilling', 'pms/purchaseBilling/index', '', 'PmsPurchaseBilling', 1, 0, 'C', '0', '0', 'pms:order:add', 'log-in', 'admin', sysdate(), '进货开单快速模式（开单即入库+最新进价回写）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907133);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (907131,907132,907133)
AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);

-- =====================================================================
-- [03] upgrade_20261125_dwx_phase3_billing.sql
-- =====================================================================
-- ============================================================
-- 滇味鲜系统改造 - 阶段3：销售开单（一步式）相关初始化
-- 1. 销货清单编号规则（XS前缀，管家婆习惯）
-- 2. 出库单允许业务来源标记（复用 remark 存来源，无需加列）
-- ============================================================

-- 销货开单编号规则：XS-yyyyMMdd-00001 每日重置
INSERT INTO `mk_number_rule` (`rule_code`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'mk_sale_billing', '销货清单号', 'XS', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', '0', 'admin', sysdate(), '销售开单快速模式单号（开单即出库）'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='mk_sale_billing');

-- 销售退货编号规则：XT-
INSERT INTO `mk_number_rule` (`rule_code`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'mk_sale_return', '销售退货单号', 'XT', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', '0', 'admin', sysdate(), '销售退货单号（一步式入库）'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='mk_sale_return');

-- 销售换货编号规则：XSH-
INSERT INTO `mk_number_rule` (`rule_code`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'mk_sale_exchange', '销售换货单号', 'XSH', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', '0', 'admin', sysdate(), '销售换货单号（换出出库+换入入库）'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='mk_sale_exchange');

-- 进货开单编号规则：JH-
INSERT INTO `mk_number_rule` (`rule_code`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'pms_purchase_billing', '进货单号', 'JH', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', '0', 'admin', sysdate(), '采购进货单号（开单即入库）'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='pms_purchase_billing');

-- 冲红单编号规则：R-
INSERT INTO `mk_number_rule` (`rule_code`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'mk_red_reverse', '冲红单号', 'R', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', '0', 'admin', sysdate(), '单据冲红（负数反向单）'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='mk_red_reverse');

SELECT '阶段3编号规则初始化完成' AS result;

-- =====================================================================
-- [04] upgrade_20261125_dwx_phase3_return_exchange_purchase.sql
-- =====================================================================
-- ============================================================
-- 滇味鲜系统改造 - 阶段3续：退货/换货/进货单（一步式）
--   1. mk_sale_return 销售退货单（录单即入库）
--   2. mk_sale_exchange 销售换货单（换出出库+换入入库）
--   3. mk_purchase_billing 进货单（开单即入库，价写回最新进价）
-- 全部幂等。
-- ============================================================

-- 1. 销售退货单
CREATE TABLE IF NOT EXISTS mk_sale_return (
    return_id      BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '退货单ID',
    return_no      VARCHAR(32)    NOT NULL                 COMMENT '退货单号（XT-）',
    customer_id    BIGINT         NOT NULL                 COMMENT '客户ID',
    warehouse_id   BIGINT         NOT NULL                 COMMENT '收货仓库ID（成品库）',
    return_amount  DECIMAL(14,2)  DEFAULT 0                COMMENT '退货总金额',
    return_reason  VARCHAR(500)                            COMMENT '退货原因/摘要',
    settle_status  CHAR(1)        DEFAULT '0'              COMMENT '结算状态（0待结算 1已现结 2已冲抵往来）',
    status         CHAR(1)        DEFAULT '1'              COMMENT '状态（1已完成，一步式）',
    is_reversed    CHAR(1)        DEFAULT '0'              COMMENT '是否已冲红（0否 1是）',
    del_flag       CHAR(1)        DEFAULT '0'              COMMENT '删除标志',
    create_by      VARCHAR(64)    DEFAULT ''               COMMENT '制单人',
    create_time    DATETIME                                COMMENT '录单时间',
    update_by      VARCHAR(64)    DEFAULT '',
    update_time    DATETIME,
    remark         VARCHAR(500)                            COMMENT '备注',
    PRIMARY KEY (return_id),
    UNIQUE KEY uk_sale_return_no (return_no),
    KEY idx_sale_return_cust (customer_id),
    KEY idx_sale_return_time (create_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售退货单（一步式入库）';

CREATE TABLE IF NOT EXISTS mk_sale_return_item (
    item_id      BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '明细ID',
    return_id    BIGINT        NOT NULL                 COMMENT '退货单ID',
    material_id  BIGINT        NOT NULL                 COMMENT '物料ID',
    quantity     INT           NOT NULL                 COMMENT '退货数量',
    unit_price   DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '退货单价',
    subtotal     DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '小计',
    is_fee       CHAR(1)       DEFAULT '0'              COMMENT '费用行（0商品行 1费用行如运费，不参与库存）',
    fee_name     VARCHAR(100)                           COMMENT '费用名称（费用行使用，如：运费）',
    remark       VARCHAR(500),
    PRIMARY KEY (item_id),
    KEY idx_sri_return (return_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售退货明细';

-- 2. 销售换货单
CREATE TABLE IF NOT EXISTS mk_sale_exchange (
    exchange_id    BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '换货单ID',
    exchange_no    VARCHAR(32)    NOT NULL                 COMMENT '换货单号（XSH-）',
    customer_id    BIGINT         NOT NULL                 COMMENT '客户ID',
    out_warehouse_id  BIGINT      NOT NULL                 COMMENT '换出仓库ID',
    in_warehouse_id   BIGINT      NOT NULL                 COMMENT '换入仓库ID',
    out_amount     DECIMAL(14,2)  DEFAULT 0                COMMENT '换出金额合计',
    in_amount      DECIMAL(14,2)  DEFAULT 0                COMMENT '换入金额合计',
    diff_amount    DECIMAL(14,2)  DEFAULT 0                COMMENT '换货差额（换出-换入，正数应收/负数应付）',
    summary        VARCHAR(500)                            COMMENT '摘要',
    status         CHAR(1)        DEFAULT '1'              COMMENT '状态（1已完成）',
    is_reversed    CHAR(1)        DEFAULT '0'              COMMENT '是否已冲红',
    del_flag       CHAR(1)        DEFAULT '0',
    create_by      VARCHAR(64)    DEFAULT '',
    create_time    DATETIME,
    update_by      VARCHAR(64)    DEFAULT '',
    update_time    DATETIME,
    remark         VARCHAR(500),
    PRIMARY KEY (exchange_id),
    UNIQUE KEY uk_sale_exchange_no (exchange_no),
    KEY idx_exchange_cust (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售换货单（换出出库+换入入库）';

CREATE TABLE IF NOT EXISTS mk_sale_exchange_item (
    item_id      BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '明细ID',
    exchange_id  BIGINT        NOT NULL                 COMMENT '换货单ID',
    direction    CHAR(1)       NOT NULL                 COMMENT '方向（0换出 1换入）',
    material_id  BIGINT        NOT NULL                 COMMENT '物料ID',
    quantity     INT           NOT NULL                 COMMENT '数量',
    unit_price   DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '单价',
    subtotal     DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '小计',
    remark       VARCHAR(500),
    PRIMARY KEY (item_id),
    KEY idx_sei_exchange (exchange_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售换货明细';

-- 3. 进货单
CREATE TABLE IF NOT EXISTS mk_purchase_billing (
    bill_id        BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '进货单ID',
    bill_no        VARCHAR(32)    NOT NULL                 COMMENT '进货单号（JH-）',
    supplier_id    BIGINT                                  COMMENT '供应商ID（wms_supplier）',
    supplier_name  VARCHAR(200)                            COMMENT '供货单位名称',
    warehouse_id   BIGINT         NOT NULL                 COMMENT '收货仓库ID',
    total_amount   DECIMAL(14,2)  DEFAULT 0                COMMENT '进货总金额',
    pay_account    VARCHAR(100)                            COMMENT '付款账户',
    pay_amount     DECIMAL(14,2)  DEFAULT 0                COMMENT '付款金额',
    discount_amount DECIMAL(14,2) DEFAULT 0               COMMENT '优惠金额',
    summary        VARCHAR(500)                            COMMENT '摘要',
    status         CHAR(1)        DEFAULT '1'              COMMENT '状态（1已完成，一步式入库）',
    is_reversed    CHAR(1)        DEFAULT '0'              COMMENT '是否已冲红',
    del_flag       CHAR(1)        DEFAULT '0',
    create_by      VARCHAR(64)    DEFAULT '',
    create_time    DATETIME,
    update_by      VARCHAR(64)    DEFAULT '',
    update_time    DATETIME,
    remark         VARCHAR(500),
    PRIMARY KEY (bill_id),
    UNIQUE KEY uk_purchase_bill_no (bill_no),
    KEY idx_purchase_supplier (supplier_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='进货单（开单即入库）';

CREATE TABLE IF NOT EXISTS mk_purchase_billing_item (
    item_id      BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '明细ID',
    bill_id      BIGINT        NOT NULL                 COMMENT '进货单ID',
    material_id  BIGINT        NOT NULL                 COMMENT '物料ID',
    quantity     INT           NOT NULL                 COMMENT '进货数量',
    unit_price   DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '进货单价（保存后回写物料最新进价）',
    subtotal     DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '小计',
    remark       VARCHAR(500),
    PRIMARY KEY (item_id),
    KEY idx_pbi_bill (bill_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='进货明细';

SELECT '阶段3续表结构完成' AS result;

-- =====================================================================
-- [05] upgrade_20261125_dwx_phase4_supplier_ap.sql
-- =====================================================================
-- ============================================================
-- 滇味鲜系统改造 - 阶段4：供应商应付台账与付款管理
--   mk_supplier_ap 供应商应付流水（进货+退款-付款核销）
--   mk_supplier_payment 供应商付款单（支持一单核销多笔进货）
-- 幂等。
-- ============================================================

-- 供应商应付流水（按进货单逐笔记应付，付款核销逐笔记录）
CREATE TABLE IF NOT EXISTS mk_supplier_ap (
    ap_id          BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '应付记录ID',
    supplier_id    BIGINT         NOT NULL                 COMMENT '供应商ID（wms_supplier）',
    ref_type       VARCHAR(20)    NOT NULL                 COMMENT '单据类型（purchase进货 return退货退款 payment付款核销）',
    ref_no         VARCHAR(32)    NOT NULL                 COMMENT '关联单据号',
    amount         DECIMAL(14,2)  NOT NULL DEFAULT 0       COMMENT '发生金额（进货正/退货退款与付款负）',
    paid_amount    DECIMAL(14,2)  DEFAULT 0                COMMENT '已核销金额（仅purchase行维护）',
    remark         VARCHAR(500),
    create_by      VARCHAR(64)    DEFAULT '',
    create_time    DATETIME,
    PRIMARY KEY (ap_id),
    KEY idx_ap_supplier (supplier_id),
    KEY idx_ap_ref (ref_type, ref_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='供应商应付流水（进货+，退货/付款-）';

-- 供应商付款单
CREATE TABLE IF NOT EXISTS mk_supplier_payment (
    payment_id     BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '付款ID',
    payment_no     VARCHAR(32)    NOT NULL                 COMMENT '付款单号',
    supplier_id    BIGINT         NOT NULL                 COMMENT '供应商ID',
    pay_amount     DECIMAL(14,2)  NOT NULL                 COMMENT '本次付款金额',
    pay_account    VARCHAR(100)                            COMMENT '付款账户',
    status         CHAR(1)        DEFAULT '1'              COMMENT '状态（1已完成）',
    is_reversed    CHAR(1)        DEFAULT '0'              COMMENT '是否已冲红',
    remark         VARCHAR(500),
    create_by      VARCHAR(64)    DEFAULT '',
    create_time    DATETIME,
    PRIMARY KEY (payment_id),
    UNIQUE KEY uk_supplier_pay_no (payment_no),
    KEY idx_payment_supplier (supplier_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='供应商付款单';

-- 付款核销明细（一笔款核销多张进货单）
CREATE TABLE IF NOT EXISTS mk_supplier_payment_item (
    item_id        BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '核销明细ID',
    payment_id     BIGINT         NOT NULL                 COMMENT '付款ID',
    ap_id          BIGINT         NOT NULL                 COMMENT '应付记录ID（进货行）',
    write_off_amt  DECIMAL(14,2)  NOT NULL                 COMMENT '本次核销金额',
    PRIMARY KEY (item_id),
    KEY idx_spi_payment (payment_id),
    KEY idx_spi_ap (ap_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='付款核销明细';

-- 进货单生成应付：由应用层在开单时插入 mk_supplier_ap(ref_type=purchase)，无需触发器。

SELECT '阶段4应付表结构完成' AS result;

-- 付款单编号规则
INSERT INTO `mk_number_rule` (`rule_code`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'pms_payment', '供应商付款单号', 'FK', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', '0', 'admin', sysdate(), '供应商付款登记单号'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='pms_payment');

-- 应付台账菜单（采购管理 > 采购订单执行，排在发票结算之前）
SET @pmsRecvDirId = (SELECT menu_id FROM sys_menu WHERE parent_id = 4197 AND path = 'receive' AND menu_type = 'M' LIMIT 1);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907140, '供应商应付', @pmsRecvDirId, 3, 'supplierAp', 'mk/supplierAp/index', '', 'MkSupplierAp', 1, 0, 'C', '0', '0', 'mk:supplierAp:list', 'money', 'admin', sysdate(), '供应商应付台账与付款管理（实时查询余额/明细/流水）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907140);

-- 幂等纠正：历史版本曾挂在营销管理>价格与返利下，统一归位到采购订单执行目录，并让发票结算排在其后
UPDATE sys_menu SET parent_id = @pmsRecvDirId, order_num = 3
WHERE menu_id = 907140 AND @pmsRecvDirId IS NOT NULL;
UPDATE sys_menu SET order_num = 4
WHERE parent_id = @pmsRecvDirId AND menu_name = '发票结算';
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907141, '付款登记', 907140, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:supplierAp:pay', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907141);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (907140,907141)
AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);

-- =====================================================================
-- [06] upgrade_20261126_dwx_gapfix.sql
-- =====================================================================
-- ============================================================
-- 滇味鲜系统改造 - 阶段6：需求缺口修复（2026-11-26）
-- 对应《滇味鲜数字化运营平台系统改造需求方案V1.3》核查缺口：
--   1. 客户价格 Excel 导入按钮权限（mk:customerPrice:import）
--   2. 价格权限按客户分类节点授权：mk_price_role_auth 表 + 按钮权限（mk:customerPrice:auth）
--   3. 物料基本条码列幂等补充（barcode，多数环境已存在）
--   4. 打印模板公司页脚信息参数（print.company.*）
-- 全部幂等（存在即跳过），可重复执行。
-- ============================================================

-- 1. 价格权限授权表（角色 × 客户分类节点，含子节点生效）
CREATE TABLE IF NOT EXISTS mk_price_role_auth (
  auth_id     BIGINT NOT NULL AUTO_INCREMENT COMMENT '授权ID',
  role_id     BIGINT NOT NULL COMMENT '角色ID（sys_role）',
  category_id BIGINT NOT NULL COMMENT '客户分类节点ID（mk_customer_category，含子节点生效）',
  create_by   VARCHAR(64) DEFAULT '' COMMENT '创建者',
  create_time DATETIME DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (auth_id),
  UNIQUE KEY uk_role_category (role_id, category_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='价格权限授权（角色×客户分类节点）';

-- 2. 物料基本条码列（幂等）
SET @has_barcode := (SELECT COUNT(1) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'barcode');
SET @ddl_barcode := IF(@has_barcode = 0,
    'ALTER TABLE wms_material ADD COLUMN barcode VARCHAR(64) NULL COMMENT ''物料条码'' AFTER unit',
    'SELECT 1');
PREPARE stmt FROM @ddl_barcode; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 3. 客户商品价格新按钮权限（挂 907120 客户商品价格菜单下）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907123, '价格导入', 907120, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:import', '#', 'admin', sysdate(), 'Excel导入客户商品价格'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907123);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907124, '价格授权', 907120, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:customerPrice:auth', '#', 'admin', sysdate(), '按客户分类节点给角色授权价格可见范围'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907124);

-- 4. 给 admin 角色分配新按钮
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (907123, 907124)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = 1 AND rm.menu_id = m.menu_id);

-- 5. 打印模板公司页脚参数（系统参数设置可改值）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '打印-公司地址', 'print.company.address', '', 'N', 'admin', sysdate(), '销货清单打印页脚公司地址'
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'print.company.address');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '打印-公司电话', 'print.company.phone', '', 'N', 'admin', sysdate(), '销货清单打印页脚公司电话'
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'print.company.phone');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '打印-收款账户', 'print.company.bank', '', 'N', 'admin', sysdate(), '销货清单打印页脚收款银行账户信息'
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'print.company.bank');

-- =====================================================================
-- [07] upgrade_20261126_goods_category_init.sql
-- =====================================================================
-- 2026-11-26 按管家婆辉煌II TOP截图初始化一级商品分类（幂等：同父同名已存在则跳过）
-- 根节点: id=1 全部商品; 「蘸碟·香辣酱」已建(id=3, order_num=1), 下方序号1..32 依次排 order_num=2..33

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '五香酸菜', 2, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='五香酸菜' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五香豆瓣', 3, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五香豆瓣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '排骨五香香辣酱', 4, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='排骨五香香辣酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '火锅底酱', 5, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='火锅底酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '野生料', 6, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='野生料' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '其他', 7, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='其他' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·烧酱', 8, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·烧酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '万家腊红油辣酱', 9, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='万家腊红油辣酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '剁椒·风味蘸', 10, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='剁椒·风味蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五·五香香辣蘸', 11, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五·五香香辣蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五·香菜·麻辣香料', 12, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五·香菜·麻辣香料' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·干碟蘸', 13, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·干碟蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·烧烤蘸', 14, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·烧烤蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·水碟蘸', 15, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·水碟蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·麻味蘸', 16, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·麻味蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·泰国酸辣', 17, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·泰国酸辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五·大蒜蘸', 18, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五·大蒜蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·南辣拌', 19, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·南辣拌' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·有辣·生辣', 20, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·有辣·生辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·口口香·麻辣', 21, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·口口香·麻辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·红油辣', 22, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·红油辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·豌豆酱', 23, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·豌豆酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·酸汤酱香酱', 24, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·酸汤酱香酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木·蘸', 25, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木·蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木·木姜子', 26, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木·木姜子' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '龙方·五阳', 27, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='龙方·五阳' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·鸡枞蘸', 28, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·鸡枞蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '千金', 29, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='千金' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '辣辣', 30, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='辣辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '干碟·辣椒菜', 31, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='干碟·辣椒菜' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五香香辣香', 32, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五香香辣香' AND del_flag='0');

-- =====================================================================
-- [08] upgrade_20261126_customer_category_init.sql
-- =====================================================================
-- 2026-11-26 按管家婆辉煌II TOP 截图初始化客户区域分类（幂等：同父同名已存在则跳过）
-- 扁平结构：全部挂 parent_id=0 顶级，与商品分类维护页一致的展示方式

INSERT INTO mk_customer_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 0, t.name, t.ord, '0', '0', 'admin', NOW() FROM (
  SELECT '滇西南市场' AS name, 1 AS ord UNION ALL
  SELECT '陆良市场', 2 UNION ALL
  SELECT '楚雄市场', 3 UNION ALL
  SELECT '曲靖市场', 4 UNION ALL
  SELECT '昆明市场', 5 UNION ALL
  SELECT '原料公司采购', 6 UNION ALL
  SELECT '嵩明市场', 7 UNION ALL
  SELECT '个旧市场', 8 UNION ALL
  SELECT '临沧市场', 9 UNION ALL
  SELECT '保山市场', 10 UNION ALL
  SELECT '文山市场', 11 UNION ALL
  SELECT '泸西市场', 12 UNION ALL
  SELECT '贵州兴义', 13 UNION ALL
  SELECT '建水市场', 14 UNION ALL
  SELECT '石林市场', 15 UNION ALL
  SELECT '师宗市场', 16 UNION ALL
  SELECT '大理市场', 17
) t
WHERE NOT EXISTS (SELECT 1 FROM mk_customer_category c WHERE c.parent_id=0 AND c.category_name=t.name AND c.del_flag='0');

-- =====================================================================
-- [09] upgrade_20261126_hide_marketing_menus.sql
-- =====================================================================
-- 2026-11-26 暂时关闭「营销管理」下的两个功能：营销活动(4004)、推广管理(4552)
-- 方式：visible='1'（左侧菜单隐藏，路由保留）；恢复执行下方注释语句即可

UPDATE sys_menu SET visible = '1' WHERE menu_id IN (4004, 4552);

-- 恢复显示：
-- UPDATE sys_menu SET visible = '0' WHERE menu_id IN (4004, 4552);

-- =====================================================================
-- [10] upgrade_20261126_material_aux_unit_price.sql
-- =====================================================================
-- 2026-11-26 商品档案补充：辅助计量单位 + 默认售价（对标管家婆辉煌II TOP）
-- aux_unit  辅助计量单位名称（如：件、箱）
-- aux_rate  换算率：1 辅助单位 = aux_rate × 基本单位数量（如 1件=24瓶 则 aux_rate=24）
-- sale_price 商品默认售价（开单取价兜底：客户专属价 -> 商品默认售价 -> 手填）

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_material' AND COLUMN_NAME='aux_unit');
SET @sql := IF(@col_exists=0,
  'ALTER TABLE wms_material ADD COLUMN aux_unit varchar(20) DEFAULT NULL COMMENT ''辅助计量单位（如：件/箱）'' AFTER unit',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_material' AND COLUMN_NAME='aux_rate');
SET @sql := IF(@col_exists=0,
  'ALTER TABLE wms_material ADD COLUMN aux_rate decimal(18,4) DEFAULT NULL COMMENT ''辅助单位换算率（1辅助单位=aux_rate×基本单位）'' AFTER aux_unit',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_material' AND COLUMN_NAME='sale_price');
SET @sql := IF(@col_exists=0,
  'ALTER TABLE wms_material ADD COLUMN sale_price decimal(18,2) DEFAULT NULL COMMENT ''商品默认售价'' AFTER cost_price',
  'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- =====================================================================
-- [11] upgrade_20261126_dwx_onestep_bill.sql
-- =====================================================================
-- 2026-11-26 出入库一步式改造：隐藏「出库复核」菜单
-- 背景：仓管一人操作，出库拣货完成即完成，无需复核；后端复核接口本就不存在。
-- 方式：visible='1'（左侧菜单隐藏，路由/文件保留，避免破坏历史数据与懒加载）；恢复执行下方注释语句即可。

UPDATE sys_menu SET visible = '1' WHERE menu_id = 2072 AND menu_name = '扫码复核';

-- 恢复显示：
-- UPDATE sys_menu SET visible = '0' WHERE menu_id = 2072;

-- =====================================================================
-- [12] upgrade_20261126_dwx_price_merge_phase1_migrate.sql
-- =====================================================================
-- =============================================================
-- 价格政策合并 - 阶段1：数据迁移（只增不删 / 幂等 / 不切流）
-- 日期：2026-11-26
-- 目标：把 mk_customer_price 的有效记录复制为 mk_price_policy 的 price_type='4' 客户商品价目价
--
-- ★ 执行前请务必备份 mk_price_policy 与 mk_customer_price 两张表
-- ★ 本脚本【不删除、不修改】mk_customer_price 任何一行；旧取价链路保持原样
-- ★ 本脚本【不改】Java 代码、前端页面、菜单；双跑校验通过前不要切流
-- ★ 重复执行不会产生重复记录（以 policy_no='CPMIG'+price_id 为幂等键）
--
-- 关键映射决策（依据源码核对）：
--   1. 单价：DECIMAL(14,2) -> DECIMAL(14,4)，数值不变，仅补精度
--   2. 有效期：旧 getDefaultPrice/selectByCustomerAndMaterial 【完全不校验日期】，
--      只有 effective_date 一个记录字段；新 applyPrice 强制 start_date<=CURDATE()<=end_date。
--      故统一写入 1900-01-01 ~ 2099-12-31，原始 effective_date 保留在 remark 中，
--      否则历史数据迁完即刻失效、双跑必然不一致。
--   3. del_flag：源表删除写 '2'，政策表删除写 '1'；源只取 del_flag='0'，目标写 '0'
--   4. status：源 '0正常/1停用' 与目标 '0启用/1停用' 语义一致，直接保留
--   5. price_locked：政策表原本无此字段，幂等新增（仅 type=4 使用）
--
-- 手工回滚（仅在确认未切流且需要撤销迁移数据时执行）：
--   DELETE FROM mk_price_policy WHERE policy_no LIKE 'CPMIG%';
--   ALTER TABLE mk_price_policy DROP COLUMN price_locked;   -- 可选，确认无其他引用后
-- =============================================================


-- ---------- 1. 政策表幂等新增 price_locked 字段 ----------
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_policy' AND COLUMN_NAME = 'price_locked');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE mk_price_policy ADD COLUMN price_locked CHAR(1) DEFAULT ''0'' COMMENT ''价格锁定（0未锁 1锁定；仅 price_type=4 使用）'' AFTER customer_level',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 2. 幂等新增取价复合索引（type + 客户 + 商品） ----------
SET @idx_exists = (SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_policy' AND INDEX_NAME = 'idx_pp_lookup');
SET @ddl = IF(@idx_exists = 0,
    'ALTER TABLE mk_price_policy ADD INDEX idx_pp_lookup (price_type, customer_id, material_id)',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 3. 字典：价格类型新增 4=客户商品价目价（幂等） ----------
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '客户商品价目价', '4', 'mk_price_type', '', 'info', 'N', '0', 'admin', NOW(), '价格政策合并迁移（2026-11-26）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'mk_price_type' AND dict_value = '4');

-- ---------- 4. 数据迁移：客户商品价格 -> 价格政策 type=4 ----------
-- 幂等键：policy_no = 'CPMIG' + 10位补零的 price_id（源表 price_id 主键唯一）
-- 用 LEFT JOIN + IS NULL 而非 NOT EXISTS，规避 MySQL 目标表自引用限制
INSERT INTO mk_price_policy (
    policy_no, policy_name, price_type, customer_id, customer_level, material_id,
    unit_price, start_date, end_date, status, del_flag, price_locked,
    create_by, create_time, update_by, update_time, remark
)
SELECT
    CONCAT('CPMIG', LPAD(cp.price_id, 10, '0')),
    LEFT(CONCAT('【迁移】',
                COALESCE(c.customer_name, CAST(cp.customer_id AS CHAR)), '-',
                COALESCE(m.material_name, CAST(cp.material_id AS CHAR))), 200),
    '4',
    cp.customer_id,
    NULL,
    cp.material_id,
    cp.default_price,
    '1900-01-01',
    '2099-12-31',
    COALESCE(cp.status, '0'),
    '0',
    COALESCE(cp.price_locked, '0'),
    COALESCE(cp.create_by, 'migrate'),
    COALESCE(cp.create_time, NOW()),
    '',
    NULL,
    CONCAT('MIGRATE:customer_price#', cp.price_id,
           ';effective_date=', COALESCE(DATE_FORMAT(cp.effective_date, '%Y-%m-%d'), 'NULL'),
           ';src_price=', cp.default_price)
FROM mk_customer_price cp
LEFT JOIN mk_customer c ON c.customer_id = cp.customer_id
LEFT JOIN wms_material m ON m.material_id = cp.material_id
LEFT JOIN mk_price_policy p ON p.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
WHERE cp.del_flag = '0'
  AND p.policy_id IS NULL;

-- ---------- 5. 迁移结果概览（只读输出） ----------
SELECT '阶段1迁移完成' AS result,
       (SELECT COUNT(*) FROM mk_customer_price WHERE del_flag = '0') AS src_active_rows,
       (SELECT COUNT(*) FROM mk_price_policy WHERE price_type = '4') AS migrated_rows,
       (SELECT COUNT(*) FROM mk_price_policy WHERE price_type = '4' AND status = '1') AS migrated_disabled_rows,
       (SELECT COUNT(*) FROM mk_price_policy WHERE price_type = '4' AND price_locked = '1') AS migrated_locked_rows;

-- ---------- 6. 逐条保真校验（只读输出，应全部 OK） ----------
SELECT
    cp.price_id                AS src_price_id,
    cp.customer_id,
    c.customer_name,
    cp.material_id,
    m.material_name,
    cp.default_price           AS src_price,
    p.unit_price               AS migrated_price,
    p.policy_no,
    CASE WHEN cp.default_price = p.unit_price THEN 'OK' ELSE 'DIFF' END AS fidelity_check
FROM mk_customer_price cp
LEFT JOIN mk_price_policy p ON p.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
LEFT JOIN mk_customer c ON c.customer_id = cp.customer_id
LEFT JOIN wms_material m ON m.material_id = cp.material_id
WHERE cp.del_flag = '0'
ORDER BY fidelity_check DESC, cp.price_id;

-- =============================================================
-- 下一步：执行 upgrade_20261126_dwx_price_merge_phase1_dualcheck.sql
-- 双跑校验全部 OK 后，才进入阶段2（统一取价 + 菜单收口）
-- =============================================================

-- =====================================================================
-- [13] upgrade_20261126_dwx_price_merge_phase3_menu.sql
-- =====================================================================
-- ============================================================
-- 价格政策合并 - 阶段3：收口菜单（客户价目表并入价格政策页）
-- 日期：2026-11-26
-- 说明：
--   1. 客户商品价格页的全部功能已抽成组件 CustomerPricePanel.vue，
--      嵌入价格政策页 Tab「客户价目表」，数据源与后端接口均未变。
--   2. 本脚本仅隐藏左侧菜单入口（visible='1'），不删除菜单/权限码。
--   3. 角色授权树查询（selectMenuTreeAll）不按 visible 过滤，
--      故已授权角色仍可在角色管理中看到并分配 mk:customerPrice:* 权限，
--      迁入 Tab 后功能照常可用。
-- 幂等：可重复执行，UPDATE 自带条件。
-- 回滚：见文件末尾。
-- ============================================================


-- 1) 备份原菜单行（仅首次创建）
CREATE TABLE IF NOT EXISTS sys_menu_bak_20261126_price_merge AS
SELECT * FROM sys_menu
WHERE menu_id IN (907120, 907121, 907122, 907123, 907124);

-- 2) 隐藏客户商品价格菜单入口（visible: 0=显示, 1=隐藏）
UPDATE sys_menu
SET visible = '1', update_by = 'admin', update_time = NOW()
WHERE menu_id = 907120 AND visible = '0';

-- 3) 验证：907120 应变为 visible=1；价格政策 9062211 保持 visible=0
SELECT menu_id, menu_name, parent_id, menu_type, visible, status, perms
FROM sys_menu
WHERE menu_id IN (9062211, 907120, 907121, 907122, 907123, 907124)
ORDER BY menu_id;

-- ============================================================
-- 回滚（如需恢复旧菜单入口）：
--   UPDATE sys_menu SET visible='0', update_by='admin', update_time=NOW()
--   WHERE menu_id=907120;
-- 恢复后前端重新登录（或清缓存）即可见到「客户商品价格」菜单。
-- ============================================================

-- =====================================================================
-- [14] upgrade_20261126_fix_material_unit_label.sql
-- =====================================================================
-- ============================================================
-- 修复商品表 unit 存了中文标签而非字典编码的历史数据
-- 现象：unit 字段存「袋」「瓶」等标签，字典编码实际是 17、18 等，
--       导致前端 unitLabel/dict-tag 查不到显示「-」。
-- 方案：按 sys_dict_data(wms_unit) 的 label→value 动态映射修正。
-- 幂等：已是编码的行 JOIN 不上，不受影响，可重复执行。
-- ============================================================

UPDATE wms_material m
JOIN sys_dict_data d
  ON d.dict_type = 'wms_unit'
 AND d.dict_label = m.unit
SET m.unit = d.dict_value;

-- 「公斤」在字典中的标签是 kg（value=3），单独映射
UPDATE wms_material SET unit = '3' WHERE unit = '公斤';

-- 自检：应返回 0 行（不再有标签形态的 unit）
SELECT 'still_bad' AS check_name, COUNT(*) AS bad_cnt
FROM wms_material m
WHERE m.del_flag = '0'
  AND m.unit IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM sys_dict_data d
    WHERE d.dict_type = 'wms_unit' AND d.dict_value = m.unit
  )
  AND m.unit NOT REGEXP '^[0-9]+$';

-- =====================================================================
-- [15] upgrade_20261126_hide_promotion_bid_menus.sql
-- =====================================================================
-- 2026-11-26 暂时关闭「营销管理」下的两个功能：推广管理(4552)、投标管理(905886)
-- 方式：仅设置 visible='1'，前端侧边栏隐藏；菜单/权限/业务数据均保留，可随时恢复。
-- 当前状态（执行前）：4552 visible=0 status=0; 905886 visible=0 status=0

UPDATE sys_menu SET visible = '1' WHERE menu_id IN (4552, 905886);

-- 执行后校验：应看到两个菜单 visible 均为 1
SELECT menu_id, menu_name, parent_id, path, visible, status
FROM sys_menu
WHERE menu_id IN (4552, 905886);

-- 恢复显示（需要时执行）：
-- UPDATE sys_menu SET visible = '0' WHERE menu_id IN (4552, 905886);

-- =====================================================================
-- [16] upgrade_20261126_rename_exchange_return_menus.sql
-- =====================================================================
-- 2026-11-26 菜单名称调整（应用户要求）
-- 换货开单 -> 销售换货；订单退货 -> 销售退货
UPDATE sys_menu SET menu_name = '销售换货' WHERE menu_id = 907132 AND menu_name = '换货开单';
UPDATE sys_menu SET menu_name = '销售退货' WHERE menu_id = 4158 AND menu_name = '订单退货';

-- =====================================================================
-- [17] upgrade_20261126_exchange_order_driven.sql
-- =====================================================================
-- 2026-11-26 销售换货改造：订单驱动换货 + 草稿/提交两步流程
-- 1) 换货单关联原订单号（选订单带出客户与换出明细）
-- 2) status 语义扩展：0=草稿 1=已完成（原默认 1，兼容历史数据）
SET @sql := IF(
  (SELECT COUNT(*) FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange' AND COLUMN_NAME = 'order_no') = 0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN order_no varchar(32) DEFAULT NULL COMMENT ''关联原销售订单号'' AFTER customer_id',
  'SELECT 1'
);
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 幂等自检
SELECT COLUMN_NAME, COLUMN_TYPE FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange' AND COLUMN_NAME = 'order_no';

-- =====================================================================
-- [18] upgrade_20261126_exchange_approval.sql
-- =====================================================================
-- ============================================================
-- 销售换货审批流升级（对齐销售退货审批）
-- 状态机：4=草稿 0=待审批 1=已完成(审批通过并过账) 2=已驳回
-- 日期：2026-11-26
-- ============================================================


-- 一、mk_sale_exchange 增加审批三字段（幂等）
SET @dbname = DATABASE();

SET @col = (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=@dbname AND TABLE_NAME='mk_sale_exchange' AND COLUMN_NAME='approve_opinion');
SET @sql = IF(@col=0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN approve_opinion VARCHAR(500) NULL COMMENT ''审批意见'' AFTER summary',
  'SELECT 1');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

SET @col = (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=@dbname AND TABLE_NAME='mk_sale_exchange' AND COLUMN_NAME='approve_by');
SET @sql = IF(@col=0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN approve_by VARCHAR(64) NULL COMMENT ''审批人'' AFTER approve_opinion',
  'SELECT 1');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

SET @col = (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=@dbname AND TABLE_NAME='mk_sale_exchange' AND COLUMN_NAME='approve_time');
SET @sql = IF(@col=0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN approve_time DATETIME NULL COMMENT ''审批时间'' AFTER approve_by',
  'SELECT 1');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- 二、审批日志表（镜像 mk_order_return_approve_log）
CREATE TABLE IF NOT EXISTS mk_sale_exchange_approve_log (
  log_id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  exchange_id     BIGINT       NOT NULL                COMMENT '换货单ID',
  action_type     CHAR(1)      NOT NULL                COMMENT '操作类型（1提交审批 2审批通过 3审批驳回）',
  approve_opinion VARCHAR(500) NULL                    COMMENT '审批意见',
  approve_by      VARCHAR(64)  NULL                    COMMENT '操作人',
  approve_time    DATETIME     NULL                    COMMENT '操作时间',
  PRIMARY KEY (log_id),
  KEY idx_seal_exchange_id (exchange_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售换货审批记录';

-- 三、存量数据迁移：旧草稿 status='0' → 新草稿 '4'（旧语义 0=草稿，新语义 0=待审批）
-- 注意：须在新版后端上线前执行
UPDATE mk_sale_exchange SET status = '4' WHERE status = '0';

-- 四、按钮权限：换货审批（镜像退货审批 marketing:return:approve）
DELETE FROM sys_role_menu WHERE menu_id IN (907134, 907135);
DELETE FROM sys_menu     WHERE menu_id IN (907134, 907135);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES (907134, '换货审批', 907132, 1, '', NULL, '', '', 1, 0, 'F', '0', '0', 'marketing:exchange:approve', '#', 'admin', sysdate(), '销售换货审批按钮'),
       (907135, '换货提交', 907132, 2, '', NULL, '', '', 1, 0, 'F', '0', '0', 'marketing:exchange:submit',  '#', 'admin', sysdate(), '销售换货提交审批按钮');

-- 授权给拥有换货页面菜单的角色
INSERT IGNORE INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, m.menu_id FROM sys_role_menu rm
JOIN sys_menu m ON m.menu_id IN (907134, 907135)
WHERE rm.menu_id = 907132;

-- 验证：
-- SHOW COLUMNS FROM mk_sale_exchange LIKE 'approve%';
-- SELECT menu_id,menu_name,perms FROM sys_menu WHERE menu_id IN (907134,907135);
-- SELECT status,COUNT(*) FROM mk_sale_exchange GROUP BY status;  -- 不应再有 '0'

-- =====================================================================
-- [19] upgrade_20261126_exchange_manual_posting.sql
-- =====================================================================
-- 销售换货：审批通过不再自动过账，改为列表「一键出入库」手动触发
-- 增加过账标记，历史已过账单据（status=1）直接标记为已过账，避免重复扣库

SET @col_exists = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange' AND COLUMN_NAME = 'stock_done'
);
SET @sql = IF(@col_exists = 0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN stock_done char(1) DEFAULT ''0'' COMMENT ''是否已过账出入库 0否 1是''',
  'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 旧逻辑下 status=1 的单据审批时已自动过账，统一标记为已过账
UPDATE mk_sale_exchange SET stock_done = '1' WHERE status = '1' AND (stock_done IS NULL OR stock_done <> '1');

-- =====================================================================
-- [20] upgrade_20261126_partial_stock_status.sql
-- =====================================================================
-- =============================================================
-- 销售开单出库 / 销售退货入库 状态口径升级
-- 日期：2026-11-26
-- 说明：
--   1. 销售开单状态字典 3/4 改标签为「部分出库发货 / 已出库发货」，码值不变，
--      报表口径 IN('2','3','4') 不受影响；
--   2. 退货状态字典新增 5=部分退货入库、6=已退货入库；
--   3. 退货明细增加 stock_in_qty（已入库数量），用于区分部分入库与全部入库；
--   4. 历史已入库退货单明细按 return_qty 初始化，退货单状态置为 6；
--   5. 全程幂等，可重复执行。
-- =============================================================

-- ---------- 1. 销售开单状态标签（只改标签，不改码值） ----------
UPDATE `sys_dict_data`
   SET `dict_label` = '部分出库发货', `list_class` = 'warning',
       `remark` = '部分明细已出库，剩余可继续出库'
 WHERE `dict_type` = 'marketing_order_status' AND `dict_value` = '3';

UPDATE `sys_dict_data`
   SET `dict_label` = '已出库发货', `list_class` = 'success',
       `remark` = '订单明细已全部出库'
 WHERE `dict_type` = 'marketing_order_status' AND `dict_value` = '4';

-- ---------- 2. 退货状态字典新增 5 / 6 ----------
INSERT INTO `sys_dict_data`
    (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`,
     `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 6, '部分退货入库', '5', 'marketing_return_status', '', 'warning', 'N', '0',
       'admin', sysdate(), '部分退货明细已入库，剩余可继续入库'
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_dict_data`
    WHERE `dict_type` = 'marketing_return_status' AND `dict_value` = '5'
)
AND EXISTS (SELECT 1 FROM `sys_dict_type` WHERE `dict_type` = 'marketing_return_status');

INSERT INTO `sys_dict_data`
    (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`,
     `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 7, '已退货入库', '6', 'marketing_return_status', '', 'success', 'N', '0',
       'admin', sysdate(), '退货明细已全部入库'
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_dict_data`
    WHERE `dict_type` = 'marketing_return_status' AND `dict_value` = '6'
)
AND EXISTS (SELECT 1 FROM `sys_dict_type` WHERE `dict_type` = 'marketing_return_status');

-- ---------- 3. 退货明细增加已入库数量 ----------
SET @col_exists = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'stock_in_qty'
);
SET @sql = IF(@col_exists = 0,
  'ALTER TABLE mk_order_return_item ADD COLUMN stock_in_qty decimal(14,2) DEFAULT 0 COMMENT ''已入库数量'' AFTER return_qty',
  'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- ---------- 4. 历史数据：已有 return_in 库存日志的退货单，明细按退货量回填 ----------
UPDATE mk_order_return_item i
JOIN mk_order_return r ON r.return_id = i.return_id
JOIN (
    SELECT DISTINCT ref_order_no FROM wms_inventory_log WHERE change_type = 'return_in'
) l ON l.ref_order_no = r.return_no
SET i.stock_in_qty = IFNULL(i.return_qty, 0)
WHERE IFNULL(i.stock_in_qty, 0) = 0;

UPDATE mk_order_return r
JOIN (
    SELECT DISTINCT ref_order_no FROM wms_inventory_log WHERE change_type = 'return_in'
) l ON l.ref_order_no = r.return_no
SET r.return_status = '6'
WHERE r.return_status = '1';

-- ---------- 校验 ----------
-- SELECT dict_value, dict_label, dict_sort FROM sys_dict_data
--  WHERE dict_type IN ('marketing_order_status','marketing_return_status') ORDER BY dict_type, dict_sort;
-- SELECT return_id, return_no, return_status FROM mk_order_return WHERE return_status IN ('5','6');

-- =====================================================================
-- [21] upgrade_20261126_exchange_status_split.sql
-- =====================================================================
-- ============================================================
-- 销售换货状态拆分：1=审批通过（待一键换货）、3=已完成（已过账）
-- 背景：原 status=1 同时表示"审批通过"与"已完成"，靠 stock_done 隐式区分，
--       导致筛选"已通过"会混入已完成单据、列表看不到"审批通过"阶段。
-- 口径（与销售开单 2/3/4、退货 5/6 一致）：
--   4 草稿  0 待审批  1 审批通过（可一键换货）  2 已驳回  3 已完成（不可再换货）
-- 幂等：可重复执行；存量 status=1 且 stock_done=1 迁移为 3。
-- ============================================================

-- 1) 更新字段注释
ALTER TABLE `mk_sale_exchange`
  MODIFY COLUMN `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci
  DEFAULT '4' COMMENT '状态（4草稿 0待审批 1审批通过待换货 2已驳回 3已完成已换货）';

-- 2) 存量已过账单据迁移为"已完成"（stock_done=1 表示库存已双向过账）
UPDATE `mk_sale_exchange`
   SET `status` = '3', `update_time` = NOW(), `update_by` = 'upgrade_status_split'
 WHERE `del_flag` = '0'
   AND `status` = '1'
   AND `stock_done` = '1';

-- 3) 校验：迁移后 1/3 分布
SELECT status, stock_done, COUNT(*) AS cnt
  FROM mk_sale_exchange
 WHERE del_flag = '0'
 GROUP BY status, stock_done
 ORDER BY status, stock_done;

-- =====================================================================
-- [22] upgrade_20261126_wms_inventory_log_enhance.sql
-- =====================================================================
-- ============================================================
-- 一键出入库流水展示增强
-- 背景：销售开单/销售退货/销售换货/单据冲红的一键出入库均已写入
--       wms_inventory_log，但写入的是字符串业务类型，而系统字典
--       wms_change_type 只有 0~7 数字值，导致流水页"变动类型"显示 "-"。
-- 处理：1) 补齐业务类型字典；2) 修正历史出库流水 change_qty 符号。
-- 范围：仅本库 RUOYI_DWX，幂等，可重复执行。
-- ============================================================

-- 1) 销售开单一键出库（ref_order_type = sale_billing）
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 9, '销售开单出库', 'outbound', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '销售开单一键出库流水'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'outbound');

-- 2) 销售退货一键入库（ref_order_type = trade_billing）
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 10, '销售退货入库', 'return_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '销售退货一键入库流水'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'return_in');

-- 3) 销售换货换出
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 11, '销售换货出库', 'exchange_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '销售换货一键出入库-换出扣库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_out');

-- 4) 销售换货换入
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 12, '销售换货入库', 'exchange_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '销售换货一键出入库-换入入库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_in');

-- 5) 进货开单入库
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 13, '进货开单入库', 'purchase_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '进货开单一键入库流水'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'purchase_in');

-- 6) 单据冲红回补 / 退回
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 14, '冲红库存回补', 'reverse_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '销货冲红库存回补'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'reverse_in');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 15, '冲红库存退回', 'reverse_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '退货/换货冲红库存退回'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'reverse_out');

-- 7) 修正历史出库流水符号：出库 change_qty 应为负数（与销售开单口径一致）
UPDATE wms_inventory_log
SET change_qty = -ABS(change_qty)
WHERE change_type IN ('exchange_out', 'reverse_out')
  AND change_qty > 0;

-- 8) 校验
SELECT dict_value, dict_label, dict_sort, status FROM sys_dict_data
WHERE dict_type = 'wms_change_type' ORDER BY dict_sort;

SELECT change_type, COUNT(*) AS cnt, MIN(change_qty) AS min_qty, MAX(change_qty) AS max_qty
FROM wms_inventory_log GROUP BY change_type ORDER BY change_type;

-- 回滚（如需）：
-- DELETE FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value IN
--   ('outbound','return_in','exchange_out','exchange_in','purchase_in','reverse_in','reverse_out');
-- 注意：回滚字典不影响历史流水符号修正。

-- =====================================================================
-- [23] approval_switch_init.sql
-- =====================================================================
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

-- =====================================================================
-- [24] red_reverse_init.sql
-- =====================================================================
-- =====================================================================
-- 销售开单冲红（红字反冲）初始化脚本
-- 功能：wms_outbound_order 冲红标识列 + 红冲单号规则（HC 前缀）+ 订单冲红按钮权限
-- 特性：可重复执行（幂等），生产上线直接重跑本脚本即可
-- 日期：2026-11-26
-- =====================================================================

-- 1. 出库单头表加冲红字段（information_schema 判断，MySQL 8 兼容）
SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_flag');
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_flag` char(1) DEFAULT ''0'' COMMENT ''冲红标识（0正常 1红字反冲）'' AFTER `total_qty`',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_ref_no');
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_ref_no` varchar(50) DEFAULT NULL COMMENT ''红冲关联单号（冲红单存原单号；原单非空=已冲红）'' AFTER `red_flag`',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 冲红过滤索引（可选加速）
SET @idx_exists := (SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND INDEX_NAME = 'idx_red_flag');
SET @ddl := IF(@idx_exists = 0,
    'ALTER TABLE `wms_outbound_order` ADD INDEX `idx_red_flag` (`red_flag`)',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2. 红冲出库单编号规则（HC 前缀，按天重置，4 位流水）
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, current_date_str, connector, status, create_by, create_time, remark, auto_enabled)
VALUES ('wms_outbound_red', 'wms', '红字反冲出库单号规则', 'HC', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '', '0', 'admin', NOW(), '销售开单冲红专用（红字反冲）', '1')
ON DUPLICATE KEY UPDATE rule_name = VALUES(rule_name);

-- 3. 销售订单「冲红」按钮权限（挂在销售开单 4100 下，固定 menu_id 9064628，幂等）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064628, '订单冲红', 4100, 13, '', NULL, '', '', 1, 0, 'F', '0', '0', 'marketing:order:red', '#', 'admin', NOW(), '销售开单冲红（红字反冲）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064628 OR perms = 'marketing:order:red');

-- 4. 授权管理员角色（角色 key 为 admin 的角色拥有全部权限，无需处理；如需显式授权其他角色请按 role_id 执行）
-- INSERT INTO sys_role_menu (role_id, menu_id) SELECT role_id, (SELECT menu_id FROM sys_menu WHERE perms='marketing:order:red' LIMIT 1) FROM sys_role WHERE role_key='admin';

-- =====================================================================
-- [25] upgrade_20261127_order_status_dict_fix.sql
-- =====================================================================
-- ============================================================
-- 订单状态字典补全：7=退货中、8=已退货
-- 背景：退货提交审批曾把订单置 6（与「已作废」撞码），已改为 7；
--       退款完成置 8。修复日期：2026-11-27
-- ============================================================

-- 7=退货中
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 7, '退货中', '7', 'marketing_order_status', '', 'warning', 'N', '0', 'admin', NOW(), '退货审批中'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='marketing_order_status' AND dict_value='7');

-- 8=已退货
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 8, '已退货', '8', 'marketing_order_status', '', 'danger', 'N', '0', 'admin', NOW(), '退款完成'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='marketing_order_status' AND dict_value='8');

-- 历史脏数据修正：退货流程误置 6 的订单（有退货单挂靠且非作废操作）恢复为 7 退货中
UPDATE mk_order o
SET o.order_status = '7'
WHERE o.order_status = '6'
  AND o.del_flag = '0'
  AND EXISTS (SELECT 1 FROM mk_order_return r WHERE r.order_id = o.order_id AND r.del_flag = '0' AND r.return_status IN ('0','1'))
  AND o.cancel_reason IS NULL;

-- =====================================================================
-- [26] upgrade_20261129_payment_collection.sql
-- =====================================================================
-- 收款管理改造（2026-11-29）
-- 目标库：RUOYI_DWX
-- 幂等：可重复执行

-- 1. 回款计划增加应收金额、退货金额
SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_payment_plan' AND column_name = 'receivable_amount');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_payment_plan ADD COLUMN receivable_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''应收金额'' AFTER plan_amount', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_payment_plan' AND column_name = 'return_amount');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_payment_plan ADD COLUMN return_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''退货金额（订单退货审核通过后自动更新）'' AFTER receivable_amount', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2. 存量计划回填：应收金额默认等于计划金额
UPDATE mk_payment_plan SET receivable_amount = plan_amount WHERE receivable_amount = 0 AND plan_amount <> 0;

-- 3. 存量计划回填：退货金额取订单已审核/已退款退货单合计
UPDATE mk_payment_plan p
SET p.return_amount = (
    SELECT IFNULL(SUM(r.return_amount), 0)
    FROM mk_order_return r
    WHERE r.order_id = p.order_id AND r.del_flag = '0' AND r.return_status IN ('1', '3')
)
WHERE p.order_id IS NOT NULL;

-- 4. 菜单：回款管理 -> 收款管理
UPDATE sys_menu SET menu_name = '收款管理' WHERE menu_id = 4110 AND menu_name = '回款管理';

-- =====================================================================
-- [27] upgrade_20261129_exchange_diff_merge.sql
-- =====================================================================
-- 换货差额并入订单收款计划（2026-11-29）
-- 目标库：RUOYI_DWX
-- 口径：净应收 = 应收金额 + 换货差额（正=应收/负=应退） - 退货金额；计划层不跟踪退款是否已执行
-- 幂等：可重复执行

-- ========== 1. 表结构 ==========

-- 1.1 收款计划增加换货差额（有符号）
SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_payment_plan' AND column_name = 'exchange_diff_amount');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_payment_plan ADD COLUMN exchange_diff_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''换货差额（正=应收，负=应退）'' AFTER return_amount', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 1.2 换货单增加订单ID
SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_sale_exchange' AND column_name = 'order_id');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_sale_exchange ADD COLUMN order_id BIGINT NULL COMMENT ''关联订单ID'' AFTER customer_id', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @idx_exists := (SELECT COUNT(*) FROM information_schema.statistics WHERE table_schema = DATABASE() AND table_name = 'mk_sale_exchange' AND index_name = 'idx_exchange_order');
SET @ddl := IF(@idx_exists = 0, 'ALTER TABLE mk_sale_exchange ADD INDEX idx_exchange_order (order_id)', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 1.3 换货单增加已退差额（退款记录仍留在换货单，与退货单一致）
SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_sale_exchange' AND column_name = 'refunded_amount');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_sale_exchange ADD COLUMN refunded_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''已退差额'' AFTER diff_amount', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_sale_exchange' AND column_name = 'refund_date');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_sale_exchange ADD COLUMN refund_date DATE NULL COMMENT ''最近退款日期''', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ========== 2. 历史数据备份（可重复执行，仅首次写入） ==========

CREATE TABLE IF NOT EXISTS mk_payment_plan_exchange_backup_20261129 LIKE mk_payment_plan;
SET @has_backup := (SELECT COUNT(*) FROM mk_payment_plan_exchange_backup_20261129);
INSERT INTO mk_payment_plan_exchange_backup_20261129
SELECT * FROM mk_payment_plan WHERE source_type = 'exchange' AND @has_backup = 0;

CREATE TABLE IF NOT EXISTS mk_payment_record_exchange_backup_20261129 LIKE mk_payment_record;
SET @has_backup := (SELECT COUNT(*) FROM mk_payment_record_exchange_backup_20261129);
INSERT INTO mk_payment_record_exchange_backup_20261129
SELECT r.* FROM mk_payment_record r
INNER JOIN mk_payment_plan p ON p.plan_id = r.plan_id
WHERE p.source_type = 'exchange' AND @has_backup = 0;

-- ========== 3. 回填换货单 order_id（仅唯一匹配的订单号） ==========

UPDATE mk_sale_exchange e
INNER JOIN (
    SELECT order_no, MIN(order_id) AS order_id, COUNT(*) AS cnt
    FROM mk_order WHERE del_flag = '0' GROUP BY order_no HAVING COUNT(*) = 1
) o ON o.order_no = e.order_no COLLATE utf8mb4_general_ci
SET e.order_id = o.order_id
WHERE e.order_id IS NULL;

-- ========== 4. 迁移历史换货结算行 ==========

-- 4.1 换货应收（settle_direction=1）的收款记录转到订单计划，作为订单真实收款
UPDATE mk_payment_record r
INNER JOIN mk_payment_plan p ON p.plan_id = r.plan_id AND p.source_type = 'exchange' AND p.settle_direction = '1'
INNER JOIN mk_sale_exchange e ON e.exchange_no COLLATE utf8mb4_general_ci = p.source_no
INNER JOIN mk_payment_plan op ON op.order_id = e.order_id AND op.plan_id <> p.plan_id
SET r.plan_id = op.plan_id,
    r.contract_id = op.contract_id,
    r.customer_id = op.customer_id;

-- 4.2 换货应退（settle_direction=2）的已退金额累计到换货单
UPDATE mk_sale_exchange e
INNER JOIN mk_payment_plan p ON p.source_type = 'exchange' AND p.settle_direction = '2' AND p.source_no = e.exchange_no COLLATE utf8mb4_general_ci
SET e.refunded_amount = IFNULL(p.actual_amount, 0),
    e.refund_date = (SELECT MAX(r.payment_date) FROM mk_payment_record r WHERE r.plan_id = p.plan_id)
WHERE IFNULL(p.actual_amount, 0) > 0;

-- 4.3 清理换货应退的历史回款记录（已备份，金额已转记到换货单）
DELETE r FROM mk_payment_record r
INNER JOIN mk_payment_plan p ON p.plan_id = r.plan_id
WHERE p.source_type = 'exchange' AND p.settle_direction = '2';

-- 4.4 删除已无关联记录的换货结算行
DELETE p FROM mk_payment_plan p
LEFT JOIN mk_payment_record r ON r.plan_id = p.plan_id
WHERE p.source_type = 'exchange' AND r.record_id IS NULL;

-- ========== 5. 按订单重算 ==========

-- 5.1 订单计划实收金额按已确认回款记录重算
UPDATE mk_payment_plan p
SET p.actual_amount = (
    SELECT IFNULL(SUM(CASE WHEN r.confirm_status = '1' THEN r.this_amount ELSE 0 END), 0)
    FROM mk_payment_record r WHERE r.plan_id = p.plan_id
)
WHERE p.order_id IS NOT NULL;

-- 5.2 换货差额 = 该订单已完成且未冲红的换货单差额合计
UPDATE mk_payment_plan p
SET p.exchange_diff_amount = IFNULL((
    SELECT SUM(e.diff_amount) FROM mk_sale_exchange e
    WHERE e.order_id = p.order_id AND e.del_flag = '0'
      AND e.status = '3' AND e.is_reversed = '0'
), 0)
WHERE p.order_id IS NOT NULL;

-- 5.3 按新口径重算回款状态
UPDATE mk_payment_plan
SET payment_status = CASE
        WHEN IFNULL(receivable_amount, plan_amount) + IFNULL(exchange_diff_amount, 0) - IFNULL(return_amount, 0) <= 0 THEN '1'
        WHEN IFNULL(actual_amount, 0) <= 0 THEN '0'
        WHEN IFNULL(actual_amount, 0) >= IFNULL(receivable_amount, plan_amount) + IFNULL(exchange_diff_amount, 0) - IFNULL(return_amount, 0) THEN '1'
        ELSE '3'
    END
WHERE order_id IS NOT NULL;

-- =====================================================================
-- [28] pms_payment_20261129.sql
-- =====================================================================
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

-- =====================================================================
-- [29] pms_order_pay_settle_dict_swap_20261129.sql
-- =====================================================================
-- 采购订单 付款方式/结算方式 字典互换后的列注释同步（仅注释，无数据变更；列定义与原库一致 varchar(20) DEFAULT '0'）
ALTER TABLE pms_purchase_order MODIFY COLUMN payment_method VARCHAR(20) DEFAULT '0' COMMENT '付款方式（字典 wms_settlement_type：0=银行转账 1=承兑汇票 2=现金）';
ALTER TABLE pms_purchase_order MODIFY COLUMN settlement_type VARCHAR(20) DEFAULT '0' COMMENT '结算方式（字典 wms_payment_method：0=现结 1=月结 2=预付）';

-- =====================================================================
-- [30] pms_approval_switch_20261129.sql
-- =====================================================================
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

-- =====================================================================
-- [31] upgrade_20261129_purchase_billing_merge.sql
-- =====================================================================
-- =====================================================================
-- 升级脚本：进货开单合并进采购订单管理（2026-11-29）
-- 目标库：RUOYI_DWX
-- 前置：无
-- 幂等：是（可重复执行）
-- 内容：
--   1. 删除「进货开单」菜单（907133）及角色关联
--   2. 采购订单管理新增「冲红」按钮权限（pms:order:red）
--   3. 清理进货开单编号规则 pms_purchase_billing
-- 来源清单：
--   - 采购订单审批通过写入供应商应付往来（mk_supplier_ap，原进货开单逻辑合并）
--   - 采购订单冲红（红字反冲镜像负数入库单 + 库存回退 + 应付冲减）
--   - 经营流水新增采购订单/采购冲红单据
--   - 打印中心进货单查询改为查采购订单（/mk/tradeBilling/purchase/detail）
-- =====================================================================

-- 1. 删除「进货开单」菜单及角色关联
DELETE FROM sys_role_menu WHERE menu_id = 907133;
DELETE FROM sys_menu WHERE menu_id = 907133 AND menu_name = '进货开单';

-- 2. 采购订单管理新增「冲红」按钮权限（pms:order:red，挂在采购订单 4434 下；menu_id 9064631 避开换货按钮 907135）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064631, '采购订单冲红', 4434, 7, '', NULL, 1, 0, 'F', '0', '0', 'pms:order:red', '#', 'admin', NOW(), '采购订单冲红（红字反冲）按钮'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064631 OR (parent_id = 4434 AND perms = 'pms:order:red'));

-- 3. 清理进货开单编号规则（模块已下线）
DELETE FROM mk_number_rule WHERE rule_code = 'pms_purchase_billing';

-- =====================================================================
-- 自检段（只读）
-- =====================================================================
-- 自检1：进货开单菜单应不存在
SELECT 'MENU_PURCHASE_BILLING_REMOVED' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907133;

-- 自检2：冲红按钮权限应存在
SELECT 'PMS_ORDER_RED_PERM_EXISTS' AS check_item,
       CASE WHEN COUNT(*) >= 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 9064631 AND perms = 'pms:order:red';

-- 自检3：进货开单编号规则应不存在
SELECT 'NUMBER_RULE_PMS_PURCHASE_REMOVED' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code = 'pms_purchase_billing';

-- 自检4：mk_purchase_billing 应无业务数据（合并前提）
SELECT 'NO_PURCHASE_BILLING_DATA' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL（存在历史进货单数据，请人工核对）' END AS check_result
FROM mk_purchase_billing;

-- =====================================================================
-- [32] upgrade_20261129_invoice_remove_pay.sql
-- =====================================================================
-- =============================================================
-- 发票结算移除付款功能（付款统一走付款管理模块）
-- 日期：2026-11-29
-- 说明：
--   1. 发票状态字典去除 3已付款 / 6部分付款
--   2. 存量发票状态 3/6 迁移为 2已审批
--   3. 删除 pms:invoice:pay 按钮权限
-- =============================================================


-- 1. 存量发票状态迁移（幂等）
UPDATE pms_invoice SET status = '2' WHERE status IN ('3', '6');

-- 2. 删除发票状态字典项（幂等：仅当存在时删除）
DELETE FROM sys_dict_data WHERE dict_type = 'pms_invoice_status' AND dict_value IN ('3', '6');

-- 3. 删除付款按钮权限（幂等）
DELETE FROM sys_menu WHERE perms = 'pms:invoice:pay';

-- =====================================================================
-- [33] pms_stocklink_20261129.sql
-- =====================================================================
-- ============================================================
-- 采购一键入库/退货一键出库 + 付款管理退货冲减联动（2026-11-29）
-- 1) pms_payment_plan 增加 return_amount（退货冲减金额）
-- 2) 存量数据回填：按有效退货单（已审批2/已退货3）汇总
-- 幂等：可重复执行
-- ============================================================

-- 1. 加列（不存在时才加）
SET @col_exists := (SELECT COUNT(1) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pms_payment_plan' AND COLUMN_NAME = 'return_amount');
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE pms_payment_plan ADD COLUMN return_amount decimal(18,2) DEFAULT 0.00 COMMENT ''退货冲减金额（有效退货单汇总）'' AFTER plan_amount',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2. 存量回填（按采购订单汇总有效退货单金额）
UPDATE pms_payment_plan p
SET p.return_amount = (
    SELECT IFNULL(SUM(r.total_amount), 0)
    FROM pms_return r
    WHERE r.order_id = p.order_id AND r.del_flag = '0' AND r.status IN ('2', '3')
)
WHERE EXISTS (
    SELECT 1 FROM pms_return r2
    WHERE r2.order_id = p.order_id AND r2.del_flag = '0' AND r2.status IN ('2', '3')
);

-- 3. 存量付款状态按净应付口径刷新（有退货冲减的计划）
UPDATE pms_payment_plan
SET payment_status = CASE
        WHEN plan_amount - IFNULL(return_amount, 0) <= 0 THEN '1'
        WHEN IFNULL(actual_amount, 0) <= 0 THEN '0'
        WHEN IFNULL(actual_amount, 0) >= plan_amount - IFNULL(return_amount, 0) THEN '1'
        ELSE '3'
    END
WHERE IFNULL(return_amount, 0) > 0;

-- 验证
SELECT plan_id, order_no, plan_amount, return_amount, actual_amount, payment_status
FROM pms_payment_plan WHERE IFNULL(return_amount, 0) > 0 LIMIT 10;

-- =====================================================================
-- [34] pms_dict_unify_pay_settle_20261129.sql
-- =====================================================================
-- 2026-11-29 付款/结算字典全站统一（新约定：付款方式=支付途径 wms_settlement_type/marketing_payment_method，结算方式=账期类 wms_payment_method）

-- 1) wms_supplier：付款方式/结算方式 两列值互换（仅首次执行生效，防止二次执行换回旧值）
SET @need_swap := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_supplier' AND COLUMN_NAME = 'payment_method'
      AND (COLUMN_COMMENT IS NULL OR COLUMN_COMMENT NOT LIKE '%wms_settlement_type%'));
UPDATE wms_supplier w
JOIN (SELECT supplier_id, payment_method pm, settlement_type st FROM wms_supplier) x ON w.supplier_id = x.supplier_id
SET w.payment_method = IF(@need_swap = 1, x.st, x.pm),
    w.settlement_type = IF(@need_swap = 1, x.pm, x.st);

-- 2) 列注释同步
ALTER TABLE wms_supplier MODIFY COLUMN payment_method VARCHAR(20) DEFAULT '0' COMMENT '付款方式（字典 wms_settlement_type：0=银行转账 1=承兑汇票 2=现金）';
ALTER TABLE wms_supplier MODIFY COLUMN settlement_type VARCHAR(20) DEFAULT '0' COMMENT '结算方式（字典 wms_payment_method：0=现结 1=月结 2=预付）';
ALTER TABLE pms_invoice_payment MODIFY COLUMN payment_method VARCHAR(20) DEFAULT '0' COMMENT '付款方式（字典 marketing_payment_method：0=银行转账 1=承兑汇票 2=现金 3=其他）';
ALTER TABLE pms_invoice MODIFY COLUMN payment_method VARCHAR(20) DEFAULT '0' COMMENT '付款方式（字典 marketing_payment_method：0=银行转账 1=承兑汇票 2=现金 3=其他）';

-- =====================================================================
-- [35] upgrade_20261130_wms_change_type_void.sql
-- =====================================================================
-- ============================================================
-- 库存流水“变动类型”补全：采购退货出库 + 换货作废回滚
-- 背景：pms 退货一键出库写入 change_type='return_out'，
--       mk 换货作废写入 'exchange_void_in' / 'exchange_void_out'，
--       但 wms_change_type 字典未配这三项，流水页直接显示英文编码。
-- 处理：补齐字典项（幂等，可重复执行）。
-- 范围：仅本库 RUOYI_DWX。
-- ============================================================

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 16, '采购退货出库', 'return_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '采购退货一键出库流水'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'return_out');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 17, '换货作废回补', 'exchange_void_in', 'wms_change_type', 'success', 'N', '0', 'admin', sysdate(), '换货单作废：回补换发出库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_in');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 18, '换货作废扣回', 'exchange_void_out', 'wms_change_type', 'danger', 'N', '0', 'admin', sysdate(), '换货单作废：扣回换回入库'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_void_out');

-- 校验
SELECT dict_sort, dict_value, dict_label, list_class, status FROM sys_dict_data
WHERE dict_type = 'wms_change_type' ORDER BY dict_sort;

-- 回滚（如需）：
-- DELETE FROM sys_dict_data WHERE dict_type='wms_change_type'
--   AND dict_value IN ('return_out','exchange_void_in','exchange_void_out');

-- =====================================================================
-- [36] upgrade_20261130_wms_location_mode.sql
-- =====================================================================
-- ============================================================================
-- 仓库库位管理模式升级脚本（仓库级开关 + 虚拟默认库位 location_id=0）
-- 目标库：RUOYI_DWX
-- 幂等：可重复执行；ALTER 通过 information_schema 判断；回填只升不降
-- 内容：
--   1) wms_warehouse 新增 enable_location（0=仅仓库级，1=启用库位管理）
--   2) 存量回填：已有真实仓位或真实库位库存的仓库置 1
--   3) 自检段（只读）
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. 新增字段（幂等）
-- ---------------------------------------------------------------------------
SET @col_exists = (
    SELECT COUNT(1) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'enable_location'
);
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE wms_warehouse ADD COLUMN enable_location TINYINT(1) NOT NULL DEFAULT 0 COMMENT ''是否启用库位管理：0仓库级 1库位级'' AFTER node_type',
    'SELECT 1');
PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- ---------------------------------------------------------------------------
-- 2.0 历史数据修正：根节点（parent_id=0）一律为仓库级 node_type=1
--     兼容早期未写入 node_type（为 0/NULL）的仓库数据
-- ---------------------------------------------------------------------------
UPDATE wms_warehouse
SET node_type = '1'
WHERE parent_id = 0
  AND del_flag = '0'
  AND (node_type IS NULL OR node_type <> '1');

-- ---------------------------------------------------------------------------
-- 2. 存量回填（只升不降，避免误关已启用库位的仓库）
--    条件 A：仓库下存在真实仓位节点（node_type=3）
--    条件 B：仓库存在 location_id > 0 的库存
-- ---------------------------------------------------------------------------
UPDATE wms_warehouse w
JOIN (
    SELECT DISTINCT parent_id AS wid
    FROM wms_warehouse
    WHERE node_type = '3' AND del_flag = '0'
) t ON t.wid = w.warehouse_id
SET w.enable_location = 1
WHERE w.node_type = '1' AND w.del_flag = '0';

UPDATE wms_warehouse w
JOIN (
    SELECT DISTINCT warehouse_id AS wid
    FROM wms_inventory
    WHERE location_id > 0 AND (del_flag IS NULL OR del_flag = '0')
) t ON t.wid = w.warehouse_id
SET w.enable_location = 1
WHERE w.node_type = '1' AND w.del_flag = '0';

-- ---------------------------------------------------------------------------
-- 3. 自检段（只读）
-- ---------------------------------------------------------------------------
SELECT 'CHECK 01 enable_location column exists' AS check_item,
       CASE WHEN COUNT(1) = 1 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('column_count=', COUNT(1)) AS detail
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'enable_location';

SELECT 'CHECK 02 warehouse total / enabled / disabled' AS check_item,
       CASE WHEN COUNT(1) = 0 THEN 'PASS' ELSE 'PASS' END AS result,
       CONCAT('total=', COUNT(1), ' enabled=', IFNULL(SUM(enable_location = 1), 0), ' disabled=', IFNULL(SUM(enable_location = 0), 0), ' (informational)') AS detail
FROM wms_warehouse
WHERE node_type = '1' AND del_flag = '0';

SELECT 'CHECK 02B root nodes with non-warehouse node_type' AS check_item,
       CASE WHEN COUNT(1) = 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('bad_root_nodes=', COUNT(1)) AS detail
FROM wms_warehouse
WHERE parent_id = 0 AND del_flag = '0' AND node_type <> '1';

SELECT 'CHECK 03 no warehouse disabled but has real location inventory' AS check_item,
       CASE WHEN COUNT(1) = 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('mismatch_warehouses=', COUNT(1)) AS detail
FROM (
    SELECT DISTINCT i.warehouse_id
    FROM wms_inventory i
    JOIN wms_warehouse w ON w.warehouse_id = i.warehouse_id
    WHERE i.location_id > 0
      AND (i.del_flag IS NULL OR i.del_flag = '0')
      AND w.node_type = '1'
      AND w.enable_location = 0
) t;

SELECT 'CHECK 04 enabled warehouse should be identifiable' AS check_item,
       CASE WHEN COUNT(1) >= 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('enabled_list=', IFNULL(GROUP_CONCAT(CONCAT(warehouse_code, ':', warehouse_name) ORDER BY warehouse_id SEPARATOR '; '), '')) AS detail
FROM wms_warehouse
WHERE node_type = '1' AND del_flag = '0' AND enable_location = 1;

-- =====================================================================
-- [37] upgrade_20261130_wms_move_transfer.sql
-- =====================================================================
-- ============================================================================
-- 移库升级为仓库调拨：源仓库 → 目标仓库
-- 目标库：RUOYI_DWX
-- 幂等：可重复执行；存量单据源/目标仓库默认回填为原 warehouse_id
-- ============================================================================

-- 1. 新增源/目标仓库字段（幂等）
SET @c1 = (SELECT COUNT(1) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order' AND COLUMN_NAME='from_warehouse_id');
SET @ddl1 = IF(@c1 = 0,
  'ALTER TABLE wms_move_order ADD COLUMN from_warehouse_id BIGINT NULL COMMENT ''源仓库ID'' AFTER move_no',
  'SELECT 1');
PREPARE s1 FROM @ddl1; EXECUTE s1; DEALLOCATE PREPARE s1;

SET @c2 = (SELECT COUNT(1) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order' AND COLUMN_NAME='to_warehouse_id');
SET @ddl2 = IF(@c2 = 0,
  'ALTER TABLE wms_move_order ADD COLUMN to_warehouse_id BIGINT NULL COMMENT ''目标仓库ID'' AFTER from_warehouse_id',
  'SELECT 1');
PREPARE s2 FROM @ddl2; EXECUTE s2; DEALLOCATE PREPARE s2;

-- 2. 存量回填
UPDATE wms_move_order
SET from_warehouse_id = warehouse_id
WHERE from_warehouse_id IS NULL;

UPDATE wms_move_order
SET to_warehouse_id = warehouse_id
WHERE to_warehouse_id IS NULL;

-- 3. 索引（幂等）
SET @i1 = (SELECT COUNT(1) FROM information_schema.STATISTICS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order' AND INDEX_NAME='idx_move_from_wh');
SET @ddl3 = IF(@i1 = 0, 'ALTER TABLE wms_move_order ADD KEY idx_move_from_wh (from_warehouse_id)', 'SELECT 1');
PREPARE s3 FROM @ddl3; EXECUTE s3; DEALLOCATE PREPARE s3;

SET @i2 = (SELECT COUNT(1) FROM information_schema.STATISTICS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order' AND INDEX_NAME='idx_move_to_wh');
SET @ddl4 = IF(@i2 = 0, 'ALTER TABLE wms_move_order ADD KEY idx_move_to_wh (to_warehouse_id)', 'SELECT 1');
PREPARE s4 FROM @ddl4; EXECUTE s4; DEALLOCATE PREPARE s4;

-- 4. 自检（只读）
SELECT 'CHECK 01 from/to warehouse columns exist' AS check_item,
       CASE WHEN COUNT(1) = 2 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('columns=', COUNT(1)) AS detail
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME='wms_move_order'
  AND COLUMN_NAME IN ('from_warehouse_id','to_warehouse_id');

SELECT 'CHECK 02 no null from/to warehouse' AS check_item,
       CASE WHEN COUNT(1) = 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('null_rows=', COUNT(1)) AS detail
FROM wms_move_order
WHERE from_warehouse_id IS NULL OR to_warehouse_id IS NULL;

-- =====================================================================
-- [38] upgrade_20261130_stock_policy.sql
-- =====================================================================
-- =============================================================
-- 升级脚本：统一库存策略（负库存政策）
-- 日期：2026-11-30
-- 说明：
--   1. 新增全局参数 wms.stock.allowNegative，统一控制 WMS 仓储、
--      营销销售开单/换货、采购退货等所有出库扣减是否允许负库存；
--      value=1 允许（库存不足扣成负数，先出库后补货），0 不允许（严格拦截）。
--   2. 仓库表新增 allow_negative 列，支持按仓库覆盖全局策略：
--      1=允许，0=不允许，NULL/空=跟随全局参数。
--   3. 历史参数 mk.stock.checkStock 已废弃并清理：判定逻辑不再读取该参数，
--      sys_config 中的存量记录一并删除（见下方第 3 步）。
--   4. 默认全局值为 1（允许），与改造前营销/采购“先出货后补货”的
--      业务现状保持一致，不阻断存量操作；如需严格管控改为 0 即可。
--   5. 控制时点：草稿不校验，仅在提交/审核/过账等实际扣减库存时校验；
--      移库/调拨属于库存位置调整，始终严格校验，不受本参数影响。
--
-- 幂等：字段已存在跳过；配置项已存在跳过；可重复执行。
-- 目标库：RUOYI_DWX
-- =============================================================

-- 1. 仓库表新增负库存策略列（幂等）
SET @col_exists := (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wms_warehouse'
      AND COLUMN_NAME = 'allow_negative'
);
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE `wms_warehouse` ADD COLUMN `allow_negative` CHAR(1) NULL DEFAULT NULL COMMENT ''负库存策略：1允许 0不允许 空跟随全局'' AFTER `enable_location`',
    'SELECT 1');
PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. 新增全局负库存参数（幂等）
INSERT INTO `sys_config`
    (`config_name`, `config_key`, `config_value`, `config_type`, `remark`, `create_by`, `create_time`)
SELECT '库存政策-允许负库存', 'wms.stock.allowNegative', '1', 'N',
       '1=允许负库存（库存不足扣成负数，先出库后补货），0=不允许（严格校验拦截）；仓库表 allow_negative 可按仓库覆盖',
       'admin', sysdate()
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_config` WHERE `config_key` = 'wms.stock.allowNegative'
);

-- 3. 清理历史库存校验参数（幂等）
DELETE FROM `sys_config` WHERE `config_key` = 'mk.stock.checkStock';

-- 4. 自检
SELECT 'wms_warehouse.allow_negative' AS check_item,
       CASE WHEN COUNT(*) > 0 THEN 'PASS' ELSE 'FAIL' END AS result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'wms_warehouse'
  AND COLUMN_NAME = 'allow_negative';

SELECT 'sys_config.wms.stock.allowNegative' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS result
FROM `sys_config`
WHERE `config_key` = 'wms.stock.allowNegative';

SELECT 'sys_config.mk.stock.checkStock 已清理' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS result
FROM `sys_config`
WHERE `config_key` = 'mk.stock.checkStock';

-- 回退语句（按需手工执行）
-- ALTER TABLE `wms_warehouse` DROP COLUMN `allow_negative`;
-- DELETE FROM `sys_config` WHERE `config_key` = 'wms.stock.allowNegative';
-- INSERT INTO `sys_config` (`config_name`, `config_key`, `config_value`, `config_type`, `remark`, `create_by`, `create_time`)
-- SELECT '库存政策-严格校验库存（旧版兼容）', 'mk.stock.checkStock', 'false', 'N',
--        '历史参数，已被 wms.stock.allowNegative 取代', 'admin', sysdate()
-- WHERE NOT EXISTS (SELECT 1 FROM `sys_config` WHERE `config_key` = 'mk.stock.checkStock');

-- =====================================================================
-- [39] upgrade_20261130_purchase_bill_flow.sql
-- =====================================================================
-- =====================================================================
-- 升级脚本：采购管理新增「经营流水」菜单（2026-11-30）
-- 目标库：RUOYI_DWX
-- 前置：无
-- 幂等：是（可重复执行）
-- 内容：
--   1. 采购订单执行(4441) 下新增「经营流水」菜单（pms/billFlow/index，权限 pms:billFlow:list）
--   2. 授权给已拥有「采购订单执行」目录的角色
--   说明：经营流水查询已按 scope 拆分，营销管理仅显示销售业务，采购管理仅显示采购订单/采购冲红
-- =====================================================================

-- 1. 新增采购管理-经营流水菜单
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907161, '经营流水', 4441, 7, 'billFlow', 'pms/billFlow/index', 1, 0, 'C', '0', '0', 'pms:billFlow:list', 'chart', 'admin', NOW(), '采购经营流水（采购订单/采购冲红）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907161 OR (parent_id = 4441 AND path = 'billFlow'));

-- 2. 授权：与「采购订单执行」目录现有授权角色保持一致
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, 907161
FROM sys_role_menu rm
WHERE rm.menu_id = 4441
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = 907161);

-- =====================================================================
-- 自检段（只读）
-- =====================================================================
SELECT 'PMS_BILL_FLOW_MENU_EXISTS' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907161 AND perms = 'pms:billFlow:list';

SELECT 'PMS_BILL_FLOW_ROLE_GRANTED' AS check_item,
       CASE WHEN COUNT(*) >= 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_role_menu WHERE menu_id = 907161;

SELECT menu_id, menu_name, order_num, path, component, perms FROM sys_menu WHERE parent_id = 4441 ORDER BY order_num;

-- =====================================================================
-- [40] fix_20261130_wms_material_expiry_flag.sql
-- =====================================================================
-- ============================================================================
-- 物料效期管理标识统一修正
-- 背景：wms_material.is_expiry_manage 同时存在 Y/N 与 1/0 两种写法，
--       系统代码只识别 1/0，导致 Y 标识的物料被当作非效期物料处理。
-- 目标库：RUOYI_DWX
-- 幂等：可重复执行；执行前备份到 wms_material_expiry_bak_20261130
-- ============================================================================

-- 1. 备份（仅首次创建时写入当时快照）
CREATE TABLE IF NOT EXISTS wms_material_expiry_bak_20261130 AS
SELECT material_id, material_code, material_name, is_expiry_manage, NOW() AS backup_time
FROM wms_material;

-- 2. 统一为 1/0
UPDATE wms_material SET is_expiry_manage = '1' WHERE is_expiry_manage = 'Y';
UPDATE wms_material SET is_expiry_manage = '0' WHERE is_expiry_manage = 'N';
UPDATE wms_material SET is_expiry_manage = '0'
WHERE is_expiry_manage IS NULL OR is_expiry_manage = '';

-- 3. 自检（只读）
SELECT 'CHECK 01 only 1/0 remained' AS check_item,
       CASE WHEN COUNT(1) = 0 THEN 'PASS' ELSE 'FAIL' END AS result,
       CONCAT('bad_rows=', COUNT(1)) AS detail
FROM wms_material
WHERE is_expiry_manage NOT IN ('0', '1') OR is_expiry_manage IS NULL;

SELECT 'CHECK 02 expiry-enabled material count' AS check_item,
       'INFO' AS result,
       CONCAT('expiry_enabled=', COUNT(1)) AS detail
FROM wms_material
WHERE is_expiry_manage = '1';

SELECT 'CHECK 03 expiry material with empty-batch inventory' AS check_item,
       'INFO' AS result,
       CONCAT('rows=', COUNT(1)) AS detail
FROM wms_inventory i
JOIN wms_material m ON m.material_id = i.material_id
WHERE m.is_expiry_manage = '1'
  AND (i.batch_no IS NULL OR i.batch_no = '')
  AND (i.del_flag IS NULL OR i.del_flag = '0');

-- =====================================================================
-- [41] mk_customer_ar_20261130.sql
-- =====================================================================
-- =============================================================
-- 营销管理 - 收款流水统计（客户应收汇总）菜单及权限
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 功能：按客户统计 累计应收 / 累计已收 / 当前剩余应收，支持应收明细、
--       收款流水下钻与导出；数据来源 mk_payment_plan / mk_payment_record
-- 特性：幂等（重复执行不产生重复菜单/授权）
-- =============================================================

-- ----------------------------
-- 0. 自检环境（目标库为滇味鲜 DWX）
-- ----------------------------
SELECT COUNT(*) AS check_dwx FROM sys_menu WHERE menu_id = 4000 AND menu_name = '营销管理';

-- ----------------------------
-- 1. 菜单：营销管理 → 销售订单执行 → 收款流水统计
-- ----------------------------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907310, '收款流水统计', 4487, 7, 'customerAr', 'mk/customerAr/index', 1, 0, 'C', '0', '0', 'mk:customerAr:list', 'money', 'admin', NOW(), '按客户统计累计应收/累计已收/当前剩余应收'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907310);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907311, '收款流水导出', 907310, 1, '#', '', 1, 0, 'F', '0', '0', 'mk:customerAr:export', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907311);

-- 修正重复执行后的名称/次序
UPDATE sys_menu SET menu_name = '收款流水统计', parent_id = 4487, order_num = 7, path = 'customerAr',
       component = 'mk/customerAr/index', perms = 'mk:customerAr:list', visible = '0', status = '0'
WHERE menu_id = 907310;
UPDATE sys_menu SET menu_name = '收款流水导出', parent_id = 907310, perms = 'mk:customerAr:export', visible = '0', status = '0'
WHERE menu_id = 907311;

-- ----------------------------
-- 2. 授权：与「收款管理(4110)」已有授权角色保持一致
-- ----------------------------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu m ON m.menu_id IN (907310, 907311)
WHERE rm.menu_id = 4110
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);

-- ----------------------------
-- 3. 自检（执行后人工核对）
-- ----------------------------
-- 3.1 收款流水统计应挂在 销售订单执行(4487) 下，次序 7
SELECT menu_id, menu_name, parent_id, order_num, path, component, perms
FROM sys_menu WHERE menu_id IN (907310, 907311) ORDER BY menu_id;

-- 3.2 授权角色数应与收款管理(4110)一致
SELECT
  (SELECT COUNT(DISTINCT role_id) FROM sys_role_menu WHERE menu_id = 907310) AS stat_roles,
  (SELECT COUNT(DISTINCT role_id) FROM sys_role_menu WHERE menu_id = 4110) AS payment_roles;

-- =====================================================================
-- [42] mk_menu_adjust_20261130.sql
-- =====================================================================
-- =============================================================
-- 营销管理菜单调整
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 1) 「经营流水」更名为「营销经营流水」
-- 2) 「收款流水统计」「营销经营流水」移动到「价格与返利」之后
--    （营销管理(4000) 下直属菜单，次序 9、10；投标管理顺延为 11）
-- 幂等：重复执行结果一致
-- =============================================================

-- 0. 自检环境
SELECT COUNT(*) AS check_dwx FROM sys_menu WHERE menu_id = 4000 AND menu_name = '营销管理';

-- 1. 更名
UPDATE sys_menu SET menu_name = '营销经营流水' WHERE menu_id = 907160;

-- 2. 投标管理顺延，腾出 9/10
UPDATE sys_menu SET order_num = 11 WHERE menu_id = 905886 AND parent_id = 4000;

-- 3. 移动到营销管理目录、价格与返利(8)之后
UPDATE sys_menu SET parent_id = 4000, order_num = 9 WHERE menu_id = 907310;
UPDATE sys_menu SET parent_id = 4000, order_num = 10 WHERE menu_id = 907160;

-- 4. 自检
SELECT menu_id, menu_name, parent_id, order_num, path, component
FROM sys_menu WHERE parent_id = 4000 ORDER BY order_num;

SELECT menu_id, menu_name, parent_id, order_num, path, component
FROM sys_menu WHERE parent_id = 4487 ORDER BY order_num;

-- =====================================================================
-- [43] pms_menu_adjust_20261130.sql
-- =====================================================================
-- =============================================================
-- 采购管理菜单调整
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 1) 「经营流水」更名为「采购业务流水」
-- 2) 「付款流水统计」「采购业务流水」移动到「编号规则」前面
--    （采购管理(4197) 下直属菜单，次序 7、8；编号规则顺延为 9）
-- 幂等：重复执行结果一致
-- =============================================================

-- 0. 自检环境
SELECT COUNT(*) AS check_dwx FROM sys_menu WHERE menu_id = 4197 AND menu_name = '采购管理';

-- 1. 更名
UPDATE sys_menu SET menu_name = '采购业务流水' WHERE menu_id = 907161;

-- 2. 编号规则顺延，腾出 7/8
UPDATE sys_menu SET order_num = 9 WHERE menu_id = 4462 AND parent_id = 4197;

-- 3. 移动到采购管理目录、编号规则(原7)之前
UPDATE sys_menu SET parent_id = 4197, order_num = 7 WHERE menu_id = 907140;
UPDATE sys_menu SET parent_id = 4197, order_num = 8 WHERE menu_id = 907161;

-- 4. 自检
SELECT menu_id, menu_name, parent_id, order_num, path, component
FROM sys_menu WHERE parent_id = 4197 ORDER BY order_num;

SELECT menu_id, menu_name, parent_id, order_num, path, component
FROM sys_menu WHERE parent_id = 4441 ORDER BY order_num;

-- =====================================================================
-- [44] pms_receive_no_audit_20261130.sql
-- =====================================================================
-- =============================================================
-- 收货验收去审核 + 去自动入库 数据迁移脚本
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 1) 历史「待审核(5)」单据迁移为「已验收(2)/部分验收(1)」
-- 2) 验收自动生成的草稿入库单作废，并解除收货单关联，避免被仓库确认造成重复入库
-- 幂等：重复执行结果一致
-- =============================================================

-- 1. 待审核 → 已验收/部分验收（存在不合格 → 部分验收）
UPDATE pms_receive
SET status = CASE WHEN IFNULL(unqualified_qty, 0) > 0 THEN '1' ELSE '2' END
WHERE status = '5';

-- 2. 解除与「验收自动生成草稿入库单」的关联
UPDATE pms_receive r
JOIN wms_inbound_order i ON i.order_id = r.inbound_order_id
SET r.inbound_order_id = NULL
WHERE i.status = '0' AND i.remark LIKE '收货单 %验收通过自动生成';

-- 3. 草稿入库单作废（已完成的入库单保留，货物已实际入库）
UPDATE wms_inbound_order
SET status = '4',
    remark = CONCAT(remark, '（已作废：验收不再生成入库单）')
WHERE status = '0' AND remark LIKE '收货单 %验收通过自动生成';

-- 4. 自检
SELECT status, COUNT(*) FROM pms_receive GROUP BY status;
SELECT order_id, order_no, status, remark FROM wms_inbound_order WHERE remark LIKE '%验收通过自动生成%';

-- =====================================================================
-- [45] pms_return_no_auto_outbound_20261130.sql
-- =====================================================================
-- =============================================================
-- 采购退货去自动出库单 数据迁移脚本
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 1) 审批自动生成的草稿出库单作废，并解除退货单关联
-- 2) 自检
-- =============================================================

-- 1. 解除与「审批自动生成草稿出库单」的关联
UPDATE pms_return r
JOIN wms_outbound_order o ON o.order_id = r.outbound_order_id
SET r.outbound_order_id = NULL
WHERE o.status = '0' AND o.remark LIKE '退货单 %审批通过自动生成%';

-- 2. 草稿出库单作废（已提交/已完成的历史单据保留，交由仓库处理，一键退货出库会拦截重复扣减）
UPDATE wms_outbound_order
SET status = '4',
    remark = CONCAT(remark, '（已作废：退货审批不再自动生成出库单）')
WHERE status = '0' AND remark LIKE '退货单 %审批通过自动生成%';

-- 3. 自检
SELECT order_id, order_no, status, remark FROM wms_outbound_order WHERE remark LIKE '%审批通过自动生成%';
SELECT return_id, return_no, status, outbound_order_id FROM pms_return;



-- =====================================================================
-- [90] 手写补齐补丁：生产基线（11-24）与开发库最终态的差异
-- =====================================================================

-- ---------- 90.1 新表：单据冲红记录 ----------
CREATE TABLE IF NOT EXISTS `mk_bill_reverse` (
  `reverse_id`      bigint       NOT NULL AUTO_INCREMENT COMMENT '冲红ID',
  `reverse_no`      varchar(32)  CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '冲红单号（R-）',
  `biz_type`        varchar(20)  CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '业务类型（sale_billing销货 sale_return退货 sale_exchange换货 purchase_billing进货）',
  `orig_no`         varchar(32)  CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '原单号',
  `reverse_amount`  decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '冲红金额（正数记录，业务上取负）',
  `reverse_reason`  varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '冲红原因（必填）',
  `status`          char(1)      CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '状态（1已冲红）',
  `create_by`       varchar(64)  CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '操作人',
  `create_time`     datetime     DEFAULT NULL COMMENT '冲红时间',
  PRIMARY KEY (`reverse_id`),
  UNIQUE KEY `uk_bill_reverse_no` (`reverse_no`),
  KEY `idx_reverse_orig` (`biz_type`,`orig_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='单据冲红记录（负数反向单）';

-- ---------- 90.2 mk_order_return_item.material_id ----------
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'material_id');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE mk_order_return_item ADD COLUMN material_id bigint DEFAULT NULL COMMENT ''物料ID'' AFTER order_item_id',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 90.4 wms_inbound_order 冲红字段 ----------
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order' AND COLUMN_NAME = 'red_flag');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE wms_inbound_order ADD COLUMN red_flag char(1) DEFAULT ''0'' COMMENT ''冲红标识（0正常 1红字反冲）'' AFTER total_amount',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order' AND COLUMN_NAME = 'red_ref_no');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE wms_inbound_order ADD COLUMN red_ref_no varchar(50) DEFAULT NULL COMMENT ''红冲关联单号（冲红单存原单号；原单非空=已冲红）'' AFTER red_flag',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 90.5 wms_outbound_order_detail 商品冗余字段 ----------
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'material_code');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE wms_outbound_order_detail ADD COLUMN material_code varchar(64) DEFAULT NULL COMMENT ''商品编码冗余'' AFTER remark,
     ADD COLUMN material_name varchar(128) DEFAULT NULL COMMENT ''商品名称冗余'',
     ADD COLUMN spec_model varchar(128) DEFAULT NULL COMMENT ''规格型号冗余'',
     ADD COLUMN unit varchar(32) DEFAULT NULL COMMENT ''计量单位冗余''',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'unit');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE wms_outbound_order_detail ADD COLUMN unit varchar(32) DEFAULT NULL COMMENT ''计量单位冗余''',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 90.6 营销管理(4000) 直属菜单最终次序 ----------
UPDATE sys_menu SET order_num = 1  WHERE menu_id = 4001;
UPDATE sys_menu SET order_num = 2  WHERE menu_id = 4002;
UPDATE sys_menu SET order_num = 3  WHERE menu_id = 4004;
UPDATE sys_menu SET order_num = 4  WHERE menu_id = 4003;
UPDATE sys_menu SET menu_name = '销售合同管理', parent_id = 4000, order_num = 5 WHERE menu_id = 4090;
UPDATE sys_menu SET parent_id = 4000, order_num = 6  WHERE menu_id = 4487;
UPDATE sys_menu SET parent_id = 4000, order_num = 7, visible = '1' WHERE menu_id = 4552;
UPDATE sys_menu SET parent_id = 4000, order_num = 8  WHERE menu_id = 9062210;
UPDATE sys_menu SET parent_id = 4000, order_num = 9  WHERE menu_id = 907310;
UPDATE sys_menu SET parent_id = 4000, order_num = 10 WHERE menu_id = 907160;
UPDATE sys_menu SET parent_id = 4000, order_num = 11, visible = '1' WHERE menu_id = 905886;
UPDATE sys_menu SET order_num = 99 WHERE menu_id = 4140;

-- ---------- 90.7 销售订单执行(4487) 子菜单最终次序 ----------
UPDATE sys_menu SET menu_name = '销售开单', parent_id = 4487, order_num = 1, path = 'order', component = 'mk/order/index' WHERE menu_id = 4100;
UPDATE sys_menu SET menu_name = '销售换货', parent_id = 4487, order_num = 2 WHERE menu_id = 907132;
UPDATE sys_menu SET parent_id = 4487, order_num = 3  WHERE menu_id = 4158;
UPDATE sys_menu SET parent_id = 4487, order_num = 4  WHERE menu_id = 4488;
UPDATE sys_menu SET parent_id = 4487, order_num = 5  WHERE menu_id = 4110;
UPDATE sys_menu SET parent_id = 4487, order_num = 6  WHERE menu_id = 4157;
UPDATE sys_menu SET parent_id = 4487, order_num = 10 WHERE menu_id = 4205;

-- ---------- 90.8 客户分类维护挂到「客户管理」，招投标档案挂到「投标管理」 ----------
UPDATE sys_menu SET parent_id = 4001, order_num = 7 WHERE menu_id = 907110;
UPDATE sys_menu SET menu_name = '招投标档案', parent_id = 905886, order_num = 8, visible = '0', path = 'bid', menu_type = 'M' WHERE menu_id = 9062200;

-- ---------- 90.9 移库管理更名 ----------
UPDATE sys_menu SET menu_name = '移库/调拨管理' WHERE menu_id = 2100 AND menu_name = '移库管理';

-- ---------- 90.9.1 营销活动显示、采购订单冲红按钮命名 ----------
UPDATE sys_menu SET visible = '0' WHERE menu_id = 4004;
UPDATE sys_menu SET menu_name = '订单冲红' WHERE menu_id = 9064631;

-- ---------- 90.10 删除被取代/空目录菜单 ----------
DELETE FROM sys_role_menu WHERE menu_id IN (907130, 907131, 4005, 4006);
DELETE FROM sys_menu WHERE menu_id IN (907130, 907131, 4005, 4006);

-- ---------- 90.11 营销经营流水(907160) 菜单 + 授权 ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907160, '营销经营流水', 4000, 10, 'billFlow', 'mk/billFlow/index', 1, 0, 'C', '0', '0', 'mk:billFlow:list', 'chart', 'admin', NOW(), '营销经营流水（销售/退货/换货/收款流水）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907160 OR perms = 'mk:billFlow:list');

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, 907160 FROM sys_role_menu rm
WHERE rm.menu_id = 4487
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = 907160);

-- ---------- 90.12 单据冲红(907150) 按钮 + 授权（挂在营销经营流水下） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907150, '单据冲红', 907160, 1, '', '', 1, 0, 'F', '0', '0', 'mk:billReverse:do', '#', 'admin', NOW(), '单据冲红按钮权限（原单保留+镜像负数单+库存往来对冲）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907150 OR perms = 'mk:billReverse:do');

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, 907150 FROM sys_role_menu rm
WHERE rm.menu_id = 907160
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = 907150);

-- ---------- 90.13 返利拆分：返利政策 + 返利结算 ----------
UPDATE sys_menu SET menu_name = '返利政策', parent_id = 9062210, order_num = 2, path = 'policy', component = 'mk/rebate/policy/index', perms = 'marketing:rebate:list', menu_type = 'C', visible = '0', icon = 'money'
WHERE menu_id = 9062221;

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907151, '返利结算', 9062210, 3, 'settle', 'mk/rebate/settle/index', 1, 0, 'C', '0', '0', 'marketing:rebate:list', 'money', 'admin', NOW(), '由返利管理页签拆分'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907151);

UPDATE sys_menu SET parent_id = 907151 WHERE menu_id IN (4212, 4213, 4214, 9062227, 9062228);

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, 907151 FROM sys_role_menu rm
WHERE rm.menu_id = 9062221
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = 907151);

-- ---------- 90.14 采购业务流水(907161) 校正（基线同名菜单为「单据打印中心」） ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907161, '采购业务流水', 4197, 8, 'billFlow', 'pms/billFlow/index', 1, 0, 'C', '0', '0', 'pms:billFlow:list', 'chart', 'admin', NOW(), '采购经营流水（采购订单/采购冲红）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907161 OR perms = 'pms:billFlow:list');

UPDATE sys_menu SET menu_name = '采购业务流水', parent_id = 4197, order_num = 8, path = 'billFlow',
       component = 'pms/billFlow/index', perms = 'pms:billFlow:list', icon = 'chart', menu_type = 'C', visible = '0'
WHERE menu_id = 907161;

-- ---------- 90.15 HR 业务表：关联流程实例ID（工作流归档/监控查询依赖） ----------
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_business_trip' AND COLUMN_NAME = 'flow_instance_id');
SET @ddl = IF(@col_exists = 0, 'ALTER TABLE biz_hr_business_trip ADD COLUMN flow_instance_id varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_clock_repair' AND COLUMN_NAME = 'flow_instance_id');
SET @ddl = IF(@col_exists = 0, 'ALTER TABLE biz_hr_clock_repair ADD COLUMN flow_instance_id varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_leave_request' AND COLUMN_NAME = 'flow_instance_id');
SET @ddl = IF(@col_exists = 0, 'ALTER TABLE biz_hr_leave_request ADD COLUMN flow_instance_id varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_outing' AND COLUMN_NAME = 'flow_instance_id');
SET @ddl = IF(@col_exists = 0, 'ALTER TABLE biz_hr_outing ADD COLUMN flow_instance_id varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_overtime' AND COLUMN_NAME = 'flow_instance_id');
SET @ddl = IF(@col_exists = 0, 'ALTER TABLE biz_hr_overtime ADD COLUMN flow_instance_id varchar(64) DEFAULT NULL COMMENT ''关联流程实例ID''', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 90.16 订单明细数量支持小数 ----------
SET @col_type := (SELECT COLUMN_TYPE FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item' AND COLUMN_NAME = 'quantity');
SET @ddl := IF(@col_type IS NOT NULL AND @col_type <> 'decimal(18,2)',
    'ALTER TABLE mk_order_item MODIFY COLUMN quantity decimal(18,2) DEFAULT NULL COMMENT ''数量（支持小数）''', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 90.17 客户商品价格挂回「客户管理」 ----------
UPDATE sys_menu SET parent_id = 4001, order_num = 8, visible = '1' WHERE menu_id = 907120;

-- ---------- 90.18 字典补齐（换货/退货/ OA 状态） ----------
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 6, '已驳回', '5', 'pms_return_status', '', 'danger', 'N', '0', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'pms_return_status' AND dict_value = '5');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 8, '已作废', '9', 'marketing_return_status', '', 'default', 'N', '0', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'marketing_return_status' AND dict_value = '9');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '出车中', '3', 'oa_driver_status', '', 'primary', 'N', '0', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_driver_status' AND dict_value = '3');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '外带使用中', '3', 'oa_seal_status', '', 'primary', 'N', '0', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_seal_status' AND dict_value = '3');

-- 回款 -> 收款 术语统一（本次收款流水改造）
UPDATE sys_dict_data SET dict_label = '待收款'   WHERE dict_type = 'marketing_payment_status' AND dict_value = '0' AND dict_label <> '待收款';
UPDATE sys_dict_data SET dict_label = '已收款'   WHERE dict_type = 'marketing_payment_status' AND dict_value = '1' AND dict_label <> '已收款';
UPDATE sys_dict_data SET dict_label = '部分收款' WHERE dict_type = 'marketing_payment_status' AND dict_value = '3' AND dict_label <> '部分收款';

-- 换货双向出入库 变动类型表述统一（换出=出库，换回=入库）
UPDATE sys_dict_data SET dict_label = '销售换货换发出库' WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_out' AND dict_label <> '销售换货换发出库';
UPDATE sys_dict_data SET dict_label = '销售换货换回入库' WHERE dict_type = 'wms_change_type' AND dict_value = 'exchange_in'  AND dict_label <> '销售换货换回入库';

-- ---------- 90.19 修复路由名重复导致的菜单 404 ----------
-- 后端路由 name = capitalize(route_name 或 path)，重名时后加入的路由会覆盖先前的，
-- 被覆盖的菜单点击后落到 404。以下菜单 path 相同且未配 route_name，补唯一路由名。
UPDATE sys_menu SET route_name = 'MkBillFlow'        WHERE menu_id = 907160 AND (route_name IS NULL OR route_name = '');
UPDATE sys_menu SET route_name = 'PmsBillFlow'       WHERE menu_id = 907161 AND (route_name IS NULL OR route_name = '');
UPDATE sys_menu SET route_name = 'MkApprovalSwitch'  WHERE menu_id = 9064626 AND (route_name IS NULL OR route_name = '');
UPDATE sys_menu SET route_name = 'PmsApprovalSwitch' WHERE menu_id = 9064629 AND (route_name IS NULL OR route_name = '');
UPDATE sys_menu SET route_name = 'FinVoucherRule'    WHERE menu_id = 906131 AND (route_name IS NULL OR route_name = '');
UPDATE sys_menu SET route_name = 'FoodBatchRule'     WHERE menu_id = 906213 AND (route_name IS NULL OR route_name = '');
UPDATE sys_menu SET route_name = 'FlowMonitorMgr'    WHERE menu_id = 9065031 AND (route_name IS NULL OR route_name = '');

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
-- [90.80] 编号规则模块归属修正（幂等）
-- 问题：hr_/pms_/wms_ 开头的编号规则被登记为 mk 模块，
--       导致「营销管理 → 编号规则」页面混入补卡/外出/出差/采购合同等规则。
-- =====================================================================
UPDATE mk_number_rule SET module = 'hr'  WHERE LEFT(rule_code, 3) = 'hr_'  AND module <> 'hr';
UPDATE mk_number_rule SET module = 'pms' WHERE LEFT(rule_code, 4) = 'pms_' AND module <> 'pms';
UPDATE mk_number_rule SET module = 'wms' WHERE LEFT(rule_code, 4) = 'wms_' AND module <> 'wms';
UPDATE mk_number_rule SET rule_name = '发货单号规则' WHERE rule_code = 'shipment' AND rule_name = '发货编号';

SELECT CONCAT('NUMBER_RULE_MODULE_MISMATCH=', COUNT(*)) AS check_result
FROM mk_number_rule
WHERE (LEFT(rule_code, 3) = 'hr_' AND module <> 'hr')
   OR (LEFT(rule_code, 4) = 'pms_' AND module <> 'pms')
   OR (LEFT(rule_code, 4) = 'wms_' AND module <> 'wms');
-- =====================================================================
-- [90.90] 编号规则前缀对齐（以开发库为标准，幂等）
-- 生产库残留旧英文前缀（SO/RT/SH/R/HT/PI/FK...），统一为开发库拼音前缀；
-- 序号长度同步。只影响后续新生成单号，不改动历史单据。
-- =====================================================================
UPDATE mk_number_rule SET prefix='RK', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='wms_inbound' AND (prefix <> 'RK' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CK', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='wms_outbound' AND (prefix <> 'CK' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='PD', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='wms_stocktake' AND (prefix <> 'PD' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='YK', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='wms_move' AND (prefix <> 'YK' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='MAT', seq_length=4, date_format='', reset_type='0' WHERE rule_code='wms_material' AND (prefix <> 'MAT' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='SUP', seq_length=4, date_format='', reset_type='0' WHERE rule_code='wms_supplier' AND (prefix <> 'SUP' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='WH', seq_length=3, date_format='', reset_type='0' WHERE rule_code='wms_warehouse' AND (prefix <> 'WH' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='XS', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='order' AND (prefix <> 'XS' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='XSF', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='shipment' AND (prefix <> 'XSF' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='XST', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='return' AND (prefix <> 'XST' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='LL', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_issue' AND (prefix <> 'LL' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='TL', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_return_material' AND (prefix <> 'TL' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='WG', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_finish_receipt' AND (prefix <> 'WG' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='JY', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='qms_insp_task' AND (prefix <> 'JY' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='NCR', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='qms_ncr' AND (prefix <> 'NCR' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='TB', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mk_bid' AND (prefix <> 'TB' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='PP', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mk_price_policy' AND (prefix <> 'PP' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='RP', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mk_rebate_policy' AND (prefix <> 'RP' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='FL', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mk_rebate_settle' AND (prefix <> 'FL' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='HT', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='contract' AND (prefix <> 'HT' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CGF', seq_length=3, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pms_payment' AND (prefix <> 'CGF' OR seq_length <> 3 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='KH', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='customer' AND (prefix <> 'KH' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='FP', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='invoice' AND (prefix <> 'FP' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CG', seq_length=3, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pms_purchase' AND (prefix <> 'CG' OR seq_length <> 3 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CGS', seq_length=3, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pms_receive' AND (prefix <> 'CGS' OR seq_length <> 3 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CGFP', seq_length=3, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pms_invoice' AND (prefix <> 'CGFP' OR seq_length <> 3 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='XJ', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='PMS_INQUIRY' AND (prefix <> 'XJ' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='HD', seq_length=2, date_format='yyyy', reset_type='3' WHERE rule_code='activity' AND (prefix <> 'HD' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyy' OR reset_type <> '3');
UPDATE mk_number_rule SET prefix='XS', seq_length=3, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='lead' AND (prefix <> 'XS' OR seq_length <> 3 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='SJ', seq_length=3, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='opportunity' AND (prefix <> 'SJ' OR seq_length <> 3 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='SB', seq_length=4, date_format='', reset_type='0' WHERE rule_code='dms_equipment' AND (prefix <> 'SB' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='BJ', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='dms_spare_part' AND (prefix <> 'BJ' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='BJIN', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='dms_spare_in' AND (prefix <> 'BJIN' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='BJOUT', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='dms_spare_out' AND (prefix <> 'BJOUT' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='EQ', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='dms_work_order' AND (prefix <> 'EQ' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='RT', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='dms_inspection_route' AND (prefix <> 'RT' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='INS', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='dms_inspection_task' AND (prefix <> 'INS' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CGSQ', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pms_request' AND (prefix <> 'CGSQ' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CGT', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pms_return' AND (prefix <> 'CGT' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CGHT', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pms_contract' AND (prefix <> 'CGHT' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CGHTB', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pms_contract_change' AND (prefix <> 'CGHTB' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CGJH', seq_length=3, date_format='yyyyMM', reset_type='2' WHERE rule_code='PMS_PLAN' AND (prefix <> 'CGJH' OR seq_length <> 3 OR IFNULL(date_format,'') <> 'yyyyMM' OR reset_type <> '2');
UPDATE mk_number_rule SET prefix='QY', seq_length=3, date_format='', reset_type='0' WHERE rule_code='safety_area' AND (prefix <> 'QY' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='SB', seq_length=3, date_format='', reset_type='0' WHERE rule_code='safety_equipment' AND (prefix <> 'SB' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='FX', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='safety_risk_point' AND (prefix <> 'FX' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='XJ', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='safety_inspection_task' AND (prefix <> 'XJ' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='YH', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='safety_hazard' AND (prefix <> 'YH' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='YL', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='safety_drill' AND (prefix <> 'YL' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='SG', seq_length=1, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='safety_incident' AND (prefix <> 'SG' OR seq_length <> 1 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='WZ', seq_length=4, date_format='', reset_type='0' WHERE rule_code='safety_emergency_material' AND (prefix <> 'WZ' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='YA', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='safety_emergency_plan' AND (prefix <> 'YA' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='PX', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='safety_training_plan' AND (prefix <> 'PX' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CAPA', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='qms_capa' AND (prefix <> 'CAPA' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CC', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='qms_complaint' AND (prefix <> 'CC' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='IA', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='qms_audit_plan' AND (prefix <> 'IA' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='MR', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='qms_mr' AND (prefix <> 'MR' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='SA', seq_length=3, date_format='', reset_type='0' WHERE rule_code='qms_supplier_audit' AND (prefix <> 'SA' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='DOC', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='qms_doc' AND (prefix <> 'DOC' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='STD', seq_length=3, date_format='', reset_type='0' WHERE rule_code='qms_std' AND (prefix <> 'STD' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='DF', seq_length=3, date_format='', reset_type='0' WHERE rule_code='qms_defect' AND (prefix <> 'DF' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='WH', seq_length=3, date_format='', reset_type='0' WHERE rule_code='safety_material' AND (prefix <> 'WH' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='Gauge', seq_length=3, date_format='', reset_type='0' WHERE rule_code='qms_gauge' AND (prefix <> 'Gauge' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='KC', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='safety_training_course' AND (prefix <> 'KC' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='WHCR', seq_length=2, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='safety_material_record' AND (prefix <> 'WHCR' OR seq_length <> 2 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='MPS', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_mps' AND (prefix <> 'MPS' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='WO', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_work_order' AND (prefix <> 'WO' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='DD', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_demand' AND (prefix <> 'DD' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='ZJ', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_qc' AND (prefix <> 'ZJ' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='KC', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_kit_check' AND (prefix <> 'KC' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='RP', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_work_report' AND (prefix <> 'RP' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='EX', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_abnormal' AND (prefix <> 'EX' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='BOM', seq_length=4, date_format='', reset_type='0' WHERE rule_code='mms_bom' AND (prefix <> 'BOM' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='RT', seq_length=4, date_format='', reset_type='0' WHERE rule_code='mms_route' AND (prefix <> 'RT' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='GX', seq_length=3, date_format='', reset_type='0' WHERE rule_code='mms_process' AND (prefix <> 'GX' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='RES', seq_length=4, date_format='', reset_type='0' WHERE rule_code='mms_resource' AND (prefix <> 'RES' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='SFT', seq_length=4, date_format='', reset_type='0' WHERE rule_code='mms_shift' AND (prefix <> 'SFT' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='SCH', seq_length=4, date_format='yyyyMMdd', reset_type='0' WHERE rule_code='mms_schedule' AND (prefix <> 'SCH' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='DI', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_dispatch' AND (prefix <> 'DI' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='DT', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_downtime' AND (prefix <> 'DT' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='OUT', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mms_outsource' AND (prefix <> 'OUT' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='TM', seq_length=2, date_format='', reset_type='0' WHERE rule_code='mms_team' AND (prefix <> 'TM' OR seq_length <> 2 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='RZ', seq_length=4, date_format='yyyy', reset_type='3' WHERE rule_code='hr_entry' AND (prefix <> 'RZ' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyy' OR reset_type <> '3');
UPDATE mk_number_rule SET prefix='ZZ', seq_length=4, date_format='yyyy', reset_type='3' WHERE rule_code='hr_regular' AND (prefix <> 'ZZ' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyy' OR reset_type <> '3');
UPDATE mk_number_rule SET prefix='DG', seq_length=4, date_format='yyyy', reset_type='3' WHERE rule_code='hr_transfer' AND (prefix <> 'DG' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyy' OR reset_type <> '3');
UPDATE mk_number_rule SET prefix='LZ', seq_length=4, date_format='yyyy', reset_type='3' WHERE rule_code='hr_leave' AND (prefix <> 'LZ' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyy' OR reset_type <> '3');
UPDATE mk_number_rule SET prefix='QJ', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='hr_leave_request' AND (prefix <> 'QJ' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='JB', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='hr_overtime' AND (prefix <> 'JB' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='HT', seq_length=4, date_format='yyyy', reset_type='3' WHERE rule_code='hr_contract' AND (prefix <> 'HT' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyy' OR reset_type <> '3');
UPDATE mk_number_rule SET prefix='ZD', seq_length=4, date_format='', reset_type='0' WHERE rule_code='hr_certificate' AND (prefix <> 'ZD' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='LW', seq_length=4, date_format='yyyy', reset_type='3' WHERE rule_code='hr_labor_agreement' AND (prefix <> 'LW' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyy' OR reset_type <> '3');
UPDATE mk_number_rule SET prefix='PWFA', seq_length=4, date_format='', reset_type='0' WHERE rule_code='hr_piecework_plan' AND (prefix <> 'PWFA' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='PWJL', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='hr_piecework_record' AND (prefix <> 'PWJL' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='JS', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='hr_temp_settlement' AND (prefix <> 'JS' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='DX', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='hr_salary_plan' AND (prefix <> 'DX' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='XM', seq_length=4, date_format='', reset_type='0' WHERE rule_code='hr_salary_item' AND (prefix <> 'XM' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='BC', seq_length=2, date_format='', reset_type='0' WHERE rule_code='hr_shift' AND (prefix <> 'BC' OR seq_length <> 2 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='GW', seq_length=4, date_format='', reset_type='0' WHERE rule_code='hr_position' AND (prefix <> 'GW' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='ORG', seq_length=3, date_format='', reset_type='0' WHERE rule_code='hr_organization' AND (prefix <> 'ORG' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='EMP', seq_length=4, date_format='', reset_type='0' WHERE rule_code='hr_employee' AND (prefix <> 'EMP' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='RT', seq_length=4, date_format='', reset_type='0' WHERE rule_code='hr_schedule_template' AND (prefix <> 'RT' OR seq_length <> 4 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='BK', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='hr_clock_repair' AND (prefix <> 'BK' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='WC', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='hr_outing' AND (prefix <> 'WC' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CC', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='hr_business_trip' AND (prefix <> 'CC' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='TB', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='bid_project' AND (prefix <> 'TB' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='MAT', seq_length=3, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='material' AND (prefix <> 'MAT' OR seq_length <> 3 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CNT', seq_length=3, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='content' AND (prefix <> 'CNT' OR seq_length <> 3 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='PV', seq_length=5, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='fin_voucher' AND (prefix <> 'PV' OR seq_length <> 5 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='AR', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='fin_ar_order' AND (prefix <> 'AR' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='AP', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='fin_ap_order' AND (prefix <> 'AP' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='CB', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='fin_cost_cf' AND (prefix <> 'CB' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='WL', seq_length=4, date_format='yyyy', reset_type='3' WHERE rule_code='fin_partner' AND (prefix <> 'WL' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyy' OR reset_type <> '3');
UPDATE mk_number_rule SET prefix='BD', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='fin_bad_debt' AND (prefix <> 'BD' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='FL', seq_length=3, date_format='', reset_type='0' WHERE rule_code='pdm_category' AND (prefix <> 'FL' OR seq_length <> 3 OR IFNULL(date_format,'') <> '' OR reset_type <> '0');
UPDATE mk_number_rule SET prefix='SQ', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pdm_material_apply' AND (prefix <> 'SQ' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='FA', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pdm_scheme' AND (prefix <> 'FA' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='TZ', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pdm_design_file' AND (prefix <> 'TZ' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='BOM', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pdm_design_bom' AND (prefix <> 'BOM' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='BG', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='pdm_change_order' AND (prefix <> 'BG' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='XSH', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mk_sale_exchange' AND (prefix <> 'XSH' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='XSR', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mk_red_reverse' AND (prefix <> 'XSR' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='HC', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='wms_outbound_red' AND (prefix <> 'HC' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='XS', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mk_sale_billing' AND (prefix <> 'XS' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');
UPDATE mk_number_rule SET prefix='XT', seq_length=4, date_format='yyyyMMdd', reset_type='1' WHERE rule_code='mk_sale_return' AND (prefix <> 'XT' OR seq_length <> 4 OR IFNULL(date_format,'') <> 'yyyyMMdd' OR reset_type <> '1');

-- 自检：与标准前缀不一致的行数（应为 0）
SELECT CONCAT('NUMBER_RULE_PREFIX_SYNCED=', COUNT(*)) AS check_result FROM mk_number_rule WHERE rule_code IN ('order','shipment','return','mk_red_reverse','pms_contract','pms_receive','pms_payment','pms_invoice','PMS_PLAN','pms_request','pms_return','pms_contract_change') AND (prefix <> 'XS' AND rule_code='order' OR prefix <> 'XSF' AND rule_code='shipment' OR prefix <> 'XST' AND rule_code='return' OR prefix <> 'XSR' AND rule_code='mk_red_reverse' OR prefix <> 'CGHT' AND rule_code='pms_contract' OR prefix <> 'CGS' AND rule_code='pms_receive' OR prefix <> 'CGF' AND rule_code='pms_payment' OR prefix <> 'CGFP' AND rule_code='pms_invoice' OR prefix <> 'CGJH' AND rule_code='PMS_PLAN' OR prefix <> 'CGSQ' AND rule_code='pms_request' OR prefix <> 'CGT' AND rule_code='pms_return' OR prefix <> 'CGHTB' AND rule_code='pms_contract_change');
SELECT 'NUMBER_RULE_PREFIX_APPLIED' AS fix_result;

-- =====================================================================
-- [90.95] 编号规则清理（幂等）
-- mk_sale_billing(销货清单号) / mk_sale_return(销售退货单号) 后端零引用
-- （全代码库无 generateNumber 调用，销货清单实际使用发货单号 shipment，
--   退货使用 return），与 order/return 语义重复，前缀 XS 与 order 撞车。
-- 直接删除，避免后续误解；历史单据编号不受影响。
-- =====================================================================
DELETE FROM mk_number_rule WHERE rule_code IN ('mk_sale_billing','mk_sale_return');

-- 自检：两条遗留规则应已删除
SELECT 'NUMBER_RULE_LEGACY_DELETED' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule
WHERE rule_code IN ('mk_sale_billing','mk_sale_return');

-- =====================================================================
-- [95] 版本登记（sys_db_version）
-- 说明：登记表在本段创建；实际执行记录（含脚本 MD5）由执行脚本
--       run_upgrade_*.bat 在 STEP 1 成功后写入，保证校验和真实。
-- =====================================================================
CREATE TABLE IF NOT EXISTS sys_db_version (
  id bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  script_name varchar(100) NOT NULL COMMENT '脚本文件名',
  script_version varchar(30) DEFAULT NULL COMMENT '脚本版本号',
  checksum varchar(64) DEFAULT NULL COMMENT '脚本MD5',
  applied_at datetime DEFAULT NULL COMMENT '执行时间',
  applied_by varchar(64) DEFAULT NULL COMMENT '执行人',
  remark varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (id),
  UNIQUE KEY uk_db_version_script (script_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='数据库升级版本登记';

-- =====================================================================-- =====================================================================
-- [99] 升级自检（只读）：全部 PASS 才算升级成功
-- =====================================================================
SELECT 'NEW_TABLES_20261201' AS check_item,
       CASE WHEN COUNT(*) = 6 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('pms_payment_plan','pms_payment_record','sys_approval_switch','mk_price_role_auth','mk_sale_exchange_approve_log','mk_bill_reverse');

SELECT 'MK_PAYMENT_PLAN_SOURCE_COLS' AS check_item,
       CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan'
  AND COLUMN_NAME IN ('source_type','source_no','settle_direction');

SELECT 'WMS_INBOUND_RED_COLS' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order'
  AND COLUMN_NAME IN ('red_flag','red_ref_no');

SELECT 'WMS_OUTBOUND_ORDER_RED_COLS' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order'
  AND COLUMN_NAME IN ('red_flag','red_ref_no');

SELECT 'WMS_OUTBOUND_DETAIL_REDUNDANT_COLS' AS check_item,
       CASE WHEN COUNT(*) = 4 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail'
  AND COLUMN_NAME IN ('material_code','material_name','spec_model','unit');

SELECT 'MK_ORDER_RETURN_ITEM_MATERIAL_ID' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'material_id';

SELECT 'MENU_907161_PURCHASE_BILL_FLOW' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907161 AND parent_id = 4197 AND perms = 'pms:billFlow:list' AND component = 'pms/billFlow/index';

SELECT 'MENU_907160_MK_BILL_FLOW' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907160 AND parent_id = 4000 AND perms = 'mk:billFlow:list';

SELECT 'MENU_907151_REBATE_SETTLE' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907151 AND parent_id = 9062210 AND component = 'mk/rebate/settle/index';

SELECT 'MENU_907150_BILL_REVERSE' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907150 AND parent_id = 907160 AND perms = 'mk:billReverse:do';

SELECT 'MENU_OLD_SALE_BILLING_REMOVED' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id IN (907130, 907131, 4005, 4006);

SELECT 'MENU_4100_UNDER_4487' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 4100 AND parent_id = 4487 AND order_num = 1;

SELECT 'MENU_9062200_UNDER_905886' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 9062200 AND parent_id = 905886 AND visible = '0';

SELECT 'MENU_4000_ORDER_FINAL' AS check_item,
       CASE WHEN COUNT(*) = 9 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE (menu_id = 4001 AND order_num = 1) OR (menu_id = 4002 AND order_num = 2)
   OR (menu_id = 4004 AND order_num = 3) OR (menu_id = 4003 AND order_num = 4)
   OR (menu_id = 4090 AND parent_id = 4000 AND order_num = 5) OR (menu_id = 4487 AND order_num = 6)
   OR (menu_id = 9062210 AND order_num = 8) OR (menu_id = 907160 AND order_num = 10) OR (menu_id = 4140 AND order_num = 99);

SELECT 'MENU_2100_MOVE_TRANSFER' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 2100 AND menu_name = '移库/调拨管理';

SELECT 'DICT_PMS_PAYMENT_STATUS' AS check_item,
       CASE WHEN COUNT(*) = 4 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_dict_data WHERE dict_type = 'pms_payment_status';

SELECT 'APPROVAL_SWITCH_SEEDS' AS check_item,
       CASE WHEN COUNT(*) >= 16 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_approval_switch;

SELECT 'NUMBER_RULE_WMS_OUTBOUND_RED' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code = 'wms_outbound_red';

SELECT 'MENU_9064631_PMS_ORDER_RED' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 9064631 AND perms = 'pms:order:red';

SELECT 'WMS_MATERIAL_AUX_COLS' AS check_item,
       CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material'
  AND COLUMN_NAME IN ('aux_unit','aux_rate','sale_price');

SELECT 'MENU_907310_CUSTOMER_AR' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907310 AND parent_id = 4000 AND order_num = 9;

SELECT 'SUPPLIER_PAY_SETTLE_COMMENT_UNIFIED' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_supplier' AND COLUMN_NAME = 'payment_method'
  AND COLUMN_COMMENT LIKE '%wms_settlement_type%';

SELECT 'PKM_PAYMENT_MENU_GRANTED' AS check_item,
       CASE WHEN COUNT(*) >= 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_role_menu WHERE menu_id = 907301;

SELECT 'HR_FLOW_INSTANCE_COLS' AS check_item,
       CASE WHEN COUNT(*) = 5 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME LIKE 'biz\_hr\_%' AND COLUMN_NAME = 'flow_instance_id';

SELECT 'MK_ORDER_ITEM_QUANTITY_DECIMAL' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item'
  AND COLUMN_NAME = 'quantity' AND COLUMN_TYPE = 'decimal(18,2)';

SELECT 'MENU_907120_UNDER_4001' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id = 907120 AND parent_id = 4001 AND order_num = 8;

SELECT 'DICT_GAPFILL_4' AS check_item,
       CASE WHEN COUNT(*) = 4 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_dict_data
WHERE (dict_type = 'pms_return_status' AND dict_value = '5')
   OR (dict_type = 'marketing_return_status' AND dict_value = '9')
   OR (dict_type = 'oa_driver_status' AND dict_value = '3')
   OR (dict_type = 'oa_seal_status' AND dict_value = '3');

SELECT 'DICT_PAYMENT_COLLECT_LABELS' AS check_item,
       CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_dict_data WHERE dict_type = 'marketing_payment_status'
  AND ((dict_value = '0' AND dict_label = '待收款') OR (dict_value = '1' AND dict_label = '已收款') OR (dict_value = '3' AND dict_label = '部分收款'));

SELECT 'DICT_EXCHANGE_LABELS' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_dict_data WHERE dict_type = 'wms_change_type'
  AND ((dict_value = 'exchange_out' AND dict_label = '销售换货换发出库') OR (dict_value = 'exchange_in' AND dict_label = '销售换货换回入库'));

SELECT 'MENU_ROUTE_NAME_UNIQUE' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM (
    SELECT CONCAT(UCASE(LEFT(IFNULL(NULLIF(route_name, ''), path), 1)), SUBSTRING(IFNULL(NULLIF(route_name, ''), path), 2)) AS rn
    FROM sys_menu WHERE menu_type = 'C' AND path IS NOT NULL AND path <> ''
    GROUP BY rn HAVING COUNT(*) > 1
) t;

SELECT 'COLLATION_CONSISTENT' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('mk_sale_exchange','mk_sale_return','mk_bill_reverse','mk_purchase_billing','mk_customer_category','mk_dealer_sell_flow','mk_supplier_ap','pms_payment_plan','pms_payment_record','wms_goods_category')
  AND TABLE_COLLATION <> @target_coll;

SELECT 'DB_VERSION_TABLE_EXISTS' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'sys_db_version';

SELECT 'UPGRADE_20261201_DONE' AS check_item, 'PASS' AS check_result;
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

