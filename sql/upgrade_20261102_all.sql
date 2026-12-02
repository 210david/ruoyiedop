-- =============================================================
-- EDOP CFSP 增量升级脚本（合并版）
-- 日期：2026-11-02
-- 版本：v1.0（合并当日 4 个独立脚本）
-- -------------------------------------------------------------
-- 本脚本合并了以下 4 项变更，按顺序执行：
--   1. 合同到期日期改为可空（空=长期有效）
--   2. 新增单文件上传上限参数 system.upload.maxFileSizeMb
--   3. 营销合同状态字典与列表权限校验补建
--   4. 销售订单状态字典补充 7=已退货
--
-- 【幂等性说明 — 重要】
--   本脚本可在同一数据库重复执行，结果一致：
--   - ALTER 使用 MODIFY，重复执行不报错
--   - INSERT 均带 NOT EXISTS 前置判断，不会重复插入
--   - 执行前会先清理历史重复数据（见第 0 段）
--
-- 【为什么需要清理重复数据】
--   sys_dict_data / sys_config / sys_menu 均无业务唯一约束
--   （sys_dict_data 仅 dict_code 自增主键，sys_config 仅 config_id，
--     sys_menu 仅 menu_id），若此前分次执行过旧脚本或人工补过数据，
--   同一 dict_type+dict_value 可能出现多条。本脚本第 0 段会保留
--   最早的一条（最小主键），删除其余重复项，并同步处理菜单的角色授权。
--
-- 适用：已有数据的客户库增量升级（新服务器首装由全量脚本覆盖）
-- 执行：mysql -uroot -p --default-character-set=utf8mb4 库名 < 本文件
--       或在 Windows 上双击同目录 run_upgrade_20261102_all.bat
-- =============================================================

-- =============================================================
-- 第 0 段：清理历史重复数据（保留最小主键的一条）
-- =============================================================

-- 0.1 字典分类：marketing_order_status / marketing_contract_status
DELETE d FROM `sys_dict_type` d
JOIN (
    SELECT `dict_type`, MIN(`dict_id`) AS keep_id
    FROM `sys_dict_type`
    WHERE `dict_type` IN ('marketing_order_status', 'marketing_contract_status')
    GROUP BY `dict_type`
    HAVING COUNT(*) > 1
) t ON d.`dict_type` = t.`dict_type`
WHERE d.`dict_id` <> t.keep_id;

-- 0.2 字典数据：同 dict_type + dict_value 只保留最小 dict_code
DELETE d FROM `sys_dict_data` d
JOIN (
    SELECT `dict_type`, `dict_value`, MIN(`dict_code`) AS keep_code
    FROM `sys_dict_data`
    WHERE `dict_type` IN ('marketing_order_status', 'marketing_contract_status')
    GROUP BY `dict_type`, `dict_value`
    HAVING COUNT(*) > 1
) t ON d.`dict_type` = t.`dict_type` AND d.`dict_value` = t.`dict_value`
WHERE d.`dict_code` <> t.keep_code;

-- 0.3 参数配置：同 config_key 只保留最小 config_id
DELETE c FROM `sys_config` c
JOIN (
    SELECT `config_key`, MIN(`config_id`) AS keep_id
    FROM `sys_config`
    WHERE `config_key` = 'system.upload.maxFileSizeMb'
    GROUP BY `config_key`
    HAVING COUNT(*) > 1
) t ON c.`config_key` = t.`config_key`
WHERE c.`config_id` <> t.keep_id;

-- 0.4 菜单：同 perms 只保留最小 menu_id
--     先把重复菜单上的角色授权迁移到保留项，再删除重复菜单
INSERT IGNORE INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT DISTINCT rm.`role_id`, t.keep_id
FROM `sys_role_menu` rm
JOIN `sys_menu` m ON m.`menu_id` = rm.`menu_id`
JOIN (
    SELECT `perms`, MIN(`menu_id`) AS keep_id
    FROM `sys_menu`
    WHERE `perms` = 'marketing:contract:list'
    GROUP BY `perms`
    HAVING COUNT(*) > 1
) t ON t.`perms` = m.`perms`
WHERE rm.`menu_id` <> t.keep_id;

DELETE rm FROM `sys_role_menu` rm
JOIN (
    SELECT DISTINCT m.`menu_id` AS dup_id
    FROM `sys_menu` m
    JOIN (
        SELECT `perms`, MIN(`menu_id`) AS keep_id
        FROM `sys_menu`
        WHERE `perms` = 'marketing:contract:list'
        GROUP BY `perms`
        HAVING COUNT(*) > 1
    ) t ON t.`perms` = m.`perms`
    WHERE m.`menu_id` <> t.keep_id
) d ON d.dup_id = rm.`menu_id`;

DELETE m FROM `sys_menu` m
JOIN (
    SELECT MIN(`menu_id`) AS keep_id, `perms`
    FROM `sys_menu`
    WHERE `perms` = 'marketing:contract:list'
    GROUP BY `perms`
    HAVING COUNT(*) > 1
) t ON t.`perms` = m.`perms`
WHERE m.`menu_id` <> t.keep_id;

-- =============================================================
-- 第 1 段：合同到期日期改为允许 NULL（NULL = 长期有效）
-- -------------------------------------------------------------
-- 原为 NOT NULL，框架/年度协议无固定终止日时无法录入，只能填远期日期，
-- 导致到期提醒与报表失真。
-- MODIFY 为幂等操作，重复执行不报错。
-- 影响：定时任务「合同过期标记」用 expire_date < CURDATE()，
--       NULL 比较结果为 NULL（WHERE 中视为 false），不会被误标过期。
-- =============================================================
ALTER TABLE `mk_contract`
    MODIFY COLUMN `expire_date` DATE NULL COMMENT '到期日期（为空表示长期有效）';

-- =============================================================
-- 第 2 段：新增单文件上传上限参数
-- -------------------------------------------------------------
-- 前端上传组件读取该值做校验与提示，避免前端写死数值与
-- nginx(client_max_body_size 80m) / 后端 multipart(100MB) 不一致。
-- =============================================================
INSERT INTO `sys_config`
    (`config_name`, `config_key`, `config_value`, `config_type`, `remark`,
     `create_by`, `create_time`)
SELECT '单文件上传上限(MB)', 'system.upload.maxFileSizeMb', '50', 'N',
       '各模块上传文件大小上限，需与 nginx client_max_body_size 保持一致',
       'admin', sysdate()
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_config` WHERE `config_key` = 'system.upload.maxFileSizeMb'
);

-- =============================================================
-- 第 3 段：营销合同状态字典与列表权限
-- -------------------------------------------------------------
-- 销售订单「关联合同」弹框依赖：状态字典（含 value=2 已生效）
-- 与 /mk/contract/list 接口权限 marketing:contract:list
-- =============================================================
INSERT INTO `sys_dict_type` (`dict_name`, `dict_type`, `status`, `remark`)
SELECT '合同状态', 'marketing_contract_status', '0', '营销合同状态'
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_dict_type` WHERE `dict_type` = 'marketing_contract_status'
);

INSERT INTO `sys_dict_data`
    (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `is_default`, `status`, `remark`)
SELECT t.sort, t.label, t.val, 'marketing_contract_status', t.dft, '0', NULL
FROM (
    SELECT 1 AS sort, '草稿'       AS label, '0' AS val, 'Y' AS dft UNION ALL
    SELECT 2, '审批中',       '1', 'N' UNION ALL
    SELECT 3, '已生效',       '2', 'N' UNION ALL
    SELECT 4, '已过期',       '3', 'N' UNION ALL
    SELECT 5, '已终止',       '4', 'N' UNION ALL
    SELECT 6, '变更审批中',   '5', 'N'
) t
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_dict_data`
    WHERE `dict_type` = 'marketing_contract_status' AND `dict_value` = t.val
);

INSERT INTO `sys_menu`
    (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `is_frame`,
     `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`)
SELECT '合同管理', 4005, 1, 'contract', 'mk/contract/index', 1, 0, 'C', '0', '0',
       'marketing:contract:list', 'list'
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_menu` WHERE `perms` = 'marketing:contract:list'
)
AND EXISTS (
    SELECT 1 FROM `sys_menu` WHERE `menu_id` = 4005
);

-- =============================================================
-- 第 4 段：销售订单状态字典补充 7 = 已退货
-- -------------------------------------------------------------
-- 退货退款完成后 MkOrderReturnServiceImpl#refundReturn 会将订单
-- 状态置为 '7'，原字典只定义到 6，导致状态列空白、筛选页签缺失。
-- 排序值取 8，排在「已作废(6, sort=7)」之后。
-- =============================================================
INSERT INTO `sys_dict_data`
    (`dict_sort`, `dict_label`, `dict_value`, `dict_type`, `css_class`,
     `list_class`, `is_default`, `status`, `create_by`, `create_time`, `remark`)
SELECT 8, '已退货', '7', 'marketing_order_status', '', 'danger', 'N', '0',
       'admin', sysdate(), '退货退款完成后由系统自动置为该状态'
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_dict_data`
    WHERE `dict_type` = 'marketing_order_status' AND `dict_value` = '7'
)
AND EXISTS (
    SELECT 1 FROM `sys_dict_type` WHERE `dict_type` = 'marketing_order_status'
);

-- =============================================================
-- 执行后自检（可选，手工执行下面语句核对）
-- =============================================================
-- 1) 到期日期应允许为空
-- SELECT IS_NULLABLE FROM information_schema.COLUMNS
--  WHERE TABLE_SCHEMA = DATABASE()
--    AND TABLE_NAME = 'mk_contract' AND COLUMN_NAME = 'expire_date';
--    期望 YES
--
-- 2) 上传上限参数应存在 1 条
-- SELECT config_key, config_value FROM sys_config
--  WHERE config_key = 'system.upload.maxFileSizeMb';
--
-- 3) 营销合同状态应 6 条；销售订单状态应 8 条（含 7 已退货）
-- SELECT dict_type, COUNT(*) FROM sys_dict_data
--  WHERE dict_type IN ('marketing_contract_status','marketing_order_status')
--  GROUP BY dict_type;
--
-- 4) 重复数据应全部为 0
-- SELECT dict_type, dict_value, COUNT(*) c FROM sys_dict_data
--  WHERE dict_type IN ('marketing_order_status','marketing_contract_status')
--  GROUP BY dict_type, dict_value HAVING c > 1;
-- SELECT config_key, COUNT(*) c FROM sys_config
--  WHERE config_key = 'system.upload.maxFileSizeMb' GROUP BY config_key HAVING c > 1;
-- SELECT perms, COUNT(*) c FROM sys_menu
--  WHERE perms = 'marketing:contract:list' GROUP BY perms HAVING c > 1;

-- =============================================================
-- 回退说明
-- -------------------------------------------------------------
-- 本次变更未修改既有业务数据，按需逆向即可：
--   1) 到期日期回退（若已有 NULL 值需先补齐到期日）：
--      ALTER TABLE `mk_contract`
--        MODIFY COLUMN `expire_date` DATE NOT NULL COMMENT '到期日期';
--   2) 删除上传上限参数：
--      DELETE FROM `sys_config` WHERE `config_key` = 'system.upload.maxFileSizeMb';
--   3) 删除已退货字典项（需先把 order_status='7' 的订单改为其他状态，
--      否则这些订单状态列会变空白）：
--      DELETE FROM `sys_dict_data`
--       WHERE `dict_type` = 'marketing_order_status' AND `dict_value` = '7';
-- 第 0 段的重复数据清理不可逆，但被删除的都是重复冗余项，不影响业务。
-- =============================================================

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
