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
