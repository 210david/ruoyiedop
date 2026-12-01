-- =====================================================================
-- EDOP LYJS 生产库升级脚本（2026-12-01，增量）
-- 目标库：edop_jsly
-- 前置  ：上一次升级包已执行（2026-11-24 基线）
-- 幂等  ：可重复执行，第二遍不新增任何数据、不报错，不删业务表
-- 用法  ：mysql -uroot -p --default-character-set=utf8mb4 edop_jsly < upgrade_20261201_all.sql
--         或直接运行同目录 run_upgrade_20261201_lyjs.bat（自动备份→执行→自检）
-- 组成  ：[91] 编号规则补齐（代码 generateNumber 已调用但库中缺失，缺失即抛异常）
--         [92] 历史未引用编号规则停用
--         [93] 版本登记（sys_db_version）
--         [94] 菜单补齐（商品管理/商品分类/客户分类/客户商品价格/销售换货/返利结算/流水统计等 25 条）
--         [95] 表结构补齐（21 张缺失业务表 + 36 个缺失字段，均幂等）
--         [99] 升级后自检（PASS/FAIL）
-- 说明  ：[91]-[94] 仅补配置数据；[95] 补缺失表结构（建表/加列均幂等，不改已有列）
-- 注意  ：执行后重启后端（编号规则有本地缓存）
-- =====================================================================

SET NAMES utf8mb4;

-- 版本标识（升级脚本会校验此项，防止服务器上用了旧版 SQL）
SELECT 'SCRIPT_VERSION 20261201_LYJS_R5' AS script_version;

-- =====================================================================
-- [91] 编号规则补齐
-- 背景：generateNumber(ruleCode) 查不到规则行时直接抛
--       ServiceException("编号规则'xxx'不存在")，对应单据无法保存。
-- 本次补齐代码已调用、库中缺失的规则，缺失清单由
-- 「代码 generateNumber 调用码」与「mk_number_rule 实际数据」全量比对得出。
-- =====================================================================

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'mk_sale_exchange', 'mk', '销售换货单号', 'XSH', 'yyyyMMdd', '1', 4, 1, 1, 0, '-', '0', '0', '1', 'admin', sysdate(), '销售换货单号（换出出库+换入入库）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'mk_sale_exchange');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'mk_red_reverse', 'mk', '冲红单号', 'R', 'yyyyMMdd', '1', 4, 1, 1, 0, '-', '0', '0', '1', 'admin', sysdate(), '单据冲红（负数反向单）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'mk_red_reverse');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'wms_outbound_red', 'wms', '红字反冲出库单号规则', 'HC', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '销售开单冲红专用（红字反冲）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'wms_outbound_red');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'hr_payroll_batch', 'hr', '薪资发放批次号规则', 'XC', 'yyyyMM', '2', 3, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '薪资发放批次号（按月重置）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'hr_payroll_batch');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'pms_consumption', 'pms', '零散采购耗用单号', 'HY', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '零散采购耗用登记单号'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'pms_consumption');

-- =====================================================================
-- [92] 清理历史遗留的未引用编号规则（统一停用，不物理删除）
-- 依据：全代码字面量扫描，以下 rule_code 在 LYJS 代码中无任何引用
-- 处理：status 置为 '1'（停用），不再参与单号生成；如需恢复改回 '0'
-- =====================================================================
UPDATE mk_number_rule SET status = '1'
 WHERE status <> '1'
   AND rule_code IN ('hr_labor_agreement','hr_organization','hr_position','hr_temp_settlement','pdm_material_apply','qms_supplier_audit');

-- =====================================================================
-- [93] 版本登记（sys_db_version）
-- =====================================================================
CREATE TABLE IF NOT EXISTS sys_db_version (
  id BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  script_name VARCHAR(200) NOT NULL COMMENT '脚本文件名',
  script_version VARCHAR(50) NOT NULL COMMENT '脚本版本号',
  checksum VARCHAR(64) DEFAULT NULL COMMENT '脚本MD5',
  applied_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '执行时间',
  applied_by VARCHAR(64) DEFAULT NULL COMMENT '执行人',
  PRIMARY KEY (id),
  KEY idx_script_version (script_version)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='数据库版本登记';

INSERT INTO sys_db_version (script_name, script_version, checksum, applied_by)
SELECT 'upgrade_20261201_all.sql', '20261201_LYJS_R5', NULL, USER() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_db_version WHERE script_version = '20261201_LYJS_R5');

-- =====================================================================
-- [94] 菜单补齐（2026-11-30 至 2026-12-01 新增，代码已上线但库中缺失）
-- 背景：商品管理/商品分类、客户分类/客户商品价格、销售换货、返利结算、流水统计等
--       菜单仅在开发库建立，未包含在历史升级包内，生产库缺失导致菜单不显示。
-- 规则：按 menu_id 判断，已存在则跳过；仅补菜单与 admin(role_id=1) 授权，
--       其他角色的授权请在【角色管理】中勾选对应菜单。
-- =====================================================================

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907100,'商品管理',2001,4,'goodsView','wms/goodsView/index','','WmsGoodsView',1,0,'C','0','0','wms:material:list','shopping','admin','2026-12-01 12:23:34','',NULL,'商品管理查询视图（左商品分类树+右明细，数据源=物料成品）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907100);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907101,'商品分类维护',2001,5,'goodsCategory','wms/goodsCategory/index','','WmsGoodsCategory',1,0,'C','0','0','wms:goodsCategory:list','tree-table','admin','2026-12-01 12:23:34','',NULL,'商品分类树前台维护（引用保护）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907101);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 9064629,'收款流水统计',4000,9,'customerAr','mk/customerAr/index',NULL,'MkCustomerAr',1,0,'C','0','0','mk:customerAr:list','money','admin','2026-11-30 23:17:47','',NULL,'按客户统计累计应收/累计已收/当前剩余应收' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=9064629);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 9064627,'营销经营流水',4000,10,'billFlow','mk/billFlow/index',NULL,'MkBillFlow',1,0,'C','0','0','pms:billFlow:list','chart','admin','2026-11-30 23:17:47','',NULL,'采购经营流水（采购订单/采购冲红）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=9064627);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 9064628,'营销经营流水',4000,10,'billFlow','mk/billFlow/index',NULL,'MkBillFlow',1,0,'C','1','0','mk:billFlow:list','chart','admin','2026-11-30 23:17:47','',NULL,'营销经营流水（销售业务）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=9064628);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907210,'审批开关',4000,90,'approvalSwitch','mk/approvalSwitch/index','','MkApprovalSwitch',1,0,'C','0','0','marketing:switch:list','switch','admin','2026-12-01 12:31:51','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907210);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907110,'客户分类维护',4001,7,'customerCategory','mk/customerCategory/index','','MkCustomerCategory',1,0,'C','0','0','mk:customerCategory:list','tree','admin','2026-12-01 12:23:34','',NULL,'客户分类树前台维护（区域市场分类，引用保护）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907110);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907120,'客户商品价格',4001,8,'customerPrice','mk/customerPrice/index','','MkCustomerPrice',1,0,'C','1','0','mk:customerPrice:list','money','admin','2026-12-01 12:23:34','',NULL,'客户×商品默认价维护（方案B自动回写）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907120);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907140,'付款流水统计',4197,7,'supplierAp','mk/supplierAp/index','','MkSupplierAp',1,0,'C','0','0','mk:supplierAp:list','money','admin','2026-12-01 12:39:27','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907140);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907161,'采购业务流水',4197,8,'billFlow','pms/billFlow/index','','PmsBillFlow',1,0,'C','0','0','pms:billFlow:list','chart','admin','2026-12-01 12:39:27','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907161);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907211,'审批开关',4197,90,'approvalSwitch','pms/approvalSwitch/index','','PmsApprovalSwitch',1,0,'C','0','0','pms:switch:list','switch','admin','2026-12-01 12:39:27','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907211);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907301,'付款管理',4441,5,'payment','pms/payment/index','','M907301',1,0,'C','0','0','pms:payment:list','money','admin','2026-12-01 12:39:27','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907301);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907132,'销售换货',4487,2,'saleExchangeBilling','mk/saleExchangeBilling/index','','MkSaleExchangeBilling',1,0,'C','0','0','mk:order:add','swap','admin','2026-12-01 12:31:28','',NULL,'销售换货一步式（换出出库+换入入库）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907132);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907102,'分类查询',907101,1,'','','','',1,0,'F','0','0','wms:goodsCategory:query','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907102);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907103,'分类新增',907101,2,'','','','',1,0,'F','0','0','wms:goodsCategory:add','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907103);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907104,'分类修改',907101,3,'','','','',1,0,'F','0','0','wms:goodsCategory:edit','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907104);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907105,'分类删除',907101,4,'','','','',1,0,'F','0','0','wms:goodsCategory:remove','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907105);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907111,'分类查询',907110,1,'','','','',1,0,'F','0','0','mk:customerCategory:query','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907111);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907112,'分类新增',907110,2,'','','','',1,0,'F','0','0','mk:customerCategory:add','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907112);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907113,'分类修改',907110,3,'','','','',1,0,'F','0','0','mk:customerCategory:edit','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907113);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907114,'分类删除',907110,4,'','','','',1,0,'F','0','0','mk:customerCategory:remove','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907114);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907121,'价格修改',907120,1,'','','','',1,0,'F','0','0','mk:customerPrice:edit','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907121);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907122,'价格删除',907120,2,'','','','',1,0,'F','0','0','mk:customerPrice:remove','#','admin','2026-12-01 12:23:34','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907122);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 907151,'返利结算',9062210,3,'settle','mk/rebate/settle/index','','',1,0,'C','0','0','marketing:rebate:list','money','admin','2026-12-01 12:31:28','',NULL,'由返利管理页签拆分' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907151);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark) SELECT 9064630,'收款流水导出',9064629,1,'#','',NULL,'',1,0,'F','0','0','mk:customerAr:export','#','admin','2026-11-30 23:17:47','',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=9064630);

-- admin 角色授权（仅当菜单存在且未授权时插入）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (907100,907101,907102,907103,907104,907105,907110,907111,907112,907113,907114,907120,907121,907122,907132,907140,907151,907161,907210,907211,907301,9064627,9064628,9064629,9064630)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = 1 AND rm.menu_id = m.menu_id);

-- =====================================================================
-- [95] 表结构补齐（2026-12-01）
-- 背景：以下业务表与字段只存在于开发库（ruoyi_lyjs），历史升级包未包含，
--       生产升级后出现：
--         Table 'edop_jsly.wms_goods_category' doesn't exist
--         Unknown column 'w.enable_location' in 'field list'
-- 规则：建表用 CREATE TABLE IF NOT EXISTS；加列前查 information_schema，
--       已存在则跳过（DO 0），脚本可重复执行。
-- 范围：新增业务表 21 张（均为配置/业务空表，无基础数据），
--       已有表新增字段 36 个。
-- =====================================================================

-- ---------------------------------------------------------------------
-- [95.1] 新增业务表
-- ---------------------------------------------------------------------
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
CREATE TABLE IF NOT EXISTS `mk_customer_category` (
  `category_id` bigint NOT NULL AUTO_INCREMENT COMMENT '客户分类ID',
  `parent_id` bigint DEFAULT '0' COMMENT '父分类ID（0=根）',
  `category_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '分类名称（如：曲靖市场/超市市场）',
  `order_num` int DEFAULT '0' COMMENT '显示顺序',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`category_id`),
  KEY `idx_cust_cat_parent` (`parent_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='客户分类树（区域市场分类）';
CREATE TABLE IF NOT EXISTS `mk_customer_change_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `change_type` varchar(20) COLLATE utf8mb4_general_ci NOT NULL COMMENT '变更类型（customer_type客户类型 parent上级经销商）',
  `old_value` varchar(200) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '变更前值',
  `new_value` varchar(200) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '变更后值',
  `change_reason` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '变更原因',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`log_id`),
  KEY `idx_change_customer` (`customer_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='客户变更日志';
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
CREATE TABLE IF NOT EXISTS `mk_dealer_profile` (
  `profile_id` bigint NOT NULL AUTO_INCREMENT COMMENT '档案ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `dealer_level` char(1) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '经销层级（1一级 2二级）',
  `auth_regions` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '授权区域（省市区JSON）',
  `auth_categories` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '授权品类（物料分类ID串）',
  `deposit_amount` decimal(14,2) DEFAULT '0.00' COMMENT '保证金（仅档案金额，收退台账独立立项）',
  `coop_start_date` date DEFAULT NULL COMMENT '合作开始日期',
  `coop_end_date` date DEFAULT NULL COMMENT '合作结束日期',
  `status` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`profile_id`),
  UNIQUE KEY `uk_customer` (`customer_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='经销商扩展档案';
CREATE TABLE IF NOT EXISTS `mk_dealer_sell_flow` (
  `flow_id` bigint NOT NULL AUTO_INCREMENT COMMENT '流向ID',
  `dealer_id` bigint NOT NULL COMMENT '经销商客户ID',
  `flow_date` date NOT NULL COMMENT '流向日期',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `batch_no` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '批次号（启用批次管理的行业/物料必填，其他可空）',
  `quantity` decimal(18,4) NOT NULL COMMENT '数量',
  `downstream_type` char(1) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '下游客户类型（1企业 2经销商 3个人 4终端不详）',
  `downstream_name` varchar(200) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '下游客户名称',
  `shipment_id` bigint DEFAULT NULL COMMENT '来源发货单ID',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`flow_id`),
  UNIQUE KEY `uk_shipment_material` (`shipment_id`,`material_id`),
  KEY `idx_flow_batch` (`batch_no`),
  KEY `idx_dealer_date` (`dealer_id`,`flow_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='经销商分销流向登记';
CREATE TABLE IF NOT EXISTS `mk_price_role_auth` (
  `auth_id` bigint NOT NULL AUTO_INCREMENT COMMENT '授权ID',
  `role_id` bigint NOT NULL COMMENT '角色ID（sys_role）',
  `category_id` bigint NOT NULL COMMENT '客户分类节点ID（mk_customer_category，含子节点生效）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (`auth_id`),
  UNIQUE KEY `uk_role_category` (`role_id`,`category_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='价格权限授权（角色×客户分类节点）';
CREATE TABLE IF NOT EXISTS `mk_rebate_offset` (
  `offset_id` bigint NOT NULL AUTO_INCREMENT COMMENT '冲抵ID',
  `settle_id` bigint NOT NULL COMMENT '返利结算单ID',
  `offset_amount` decimal(14,2) NOT NULL COMMENT '本次冲抵金额',
  `offset_date` date NOT NULL COMMENT '冲抵日期',
  `audit_status` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '审批状态（0待财务审核 1审核通过 2驳回）——一级审批，财务审核通过即生效',
  `audit_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审核人',
  `audit_time` datetime DEFAULT NULL COMMENT '审核时间',
  `audit_opinion` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审核意见',
  `msg_id` bigint DEFAULT NULL COMMENT '财务待办消息ID（消息中心推送，红票开票依据）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`offset_id`),
  KEY `idx_offset_settle` (`settle_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='返利冲抵台账';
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
CREATE TABLE IF NOT EXISTS `wms_goods_category` (
  `category_id` bigint NOT NULL AUTO_INCREMENT COMMENT '商品分类ID',
  `parent_id` bigint DEFAULT '0' COMMENT '父分类ID（0=根）',
  `category_name` varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '分类名称',
  `order_num` int DEFAULT '0' COMMENT '显示顺序',
  `status` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`category_id`),
  KEY `idx_goods_cat_parent` (`parent_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='商品分类树（销售视角，成品分类）';

-- ---------------------------------------------------------------------
-- [95.2] 已有表新增字段（36 个）
-- ---------------------------------------------------------------------
-- 95-C1 biz_hr_business_trip.flow_instance_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `biz_hr_business_trip` ADD COLUMN `flow_instance_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''关联流程实例ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_business_trip' AND COLUMN_NAME = 'flow_instance_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C2 biz_hr_clock_repair.flow_instance_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `biz_hr_clock_repair` ADD COLUMN `flow_instance_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''关联流程实例ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_clock_repair' AND COLUMN_NAME = 'flow_instance_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C3 biz_hr_leave_request.flow_instance_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `biz_hr_leave_request` ADD COLUMN `flow_instance_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''关联流程实例ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_leave_request' AND COLUMN_NAME = 'flow_instance_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C4 biz_hr_outing.flow_instance_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `biz_hr_outing` ADD COLUMN `flow_instance_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''关联流程实例ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_outing' AND COLUMN_NAME = 'flow_instance_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C5 biz_hr_overtime.flow_instance_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `biz_hr_overtime` ADD COLUMN `flow_instance_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''关联流程实例ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'biz_hr_overtime' AND COLUMN_NAME = 'flow_instance_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C6 mk_customer.category_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_customer` ADD COLUMN `category_id` bigint NULL COMMENT ''客户分类ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer' AND COLUMN_NAME = 'category_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C7 mk_order.settle_type
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_order` ADD COLUMN `settle_type` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT ''0'' COMMENT ''结算方式（0现结 1账期）——个人客户强制0''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order' AND COLUMN_NAME = 'settle_type');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C8 mk_order_return_item.material_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_order_return_item` ADD COLUMN `material_id` bigint NULL COMMENT ''物料ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'material_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C9 mk_order_return_item.stock_in_qty
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_order_return_item` ADD COLUMN `stock_in_qty` decimal(14,2) NULL DEFAULT 0.00 COMMENT ''已入库数量''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_return_item' AND COLUMN_NAME = 'stock_in_qty');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C10 mk_payment_plan.source_type
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `source_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT ''order'' COMMENT ''来源类型：order订单 exchange换货''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'source_type');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C11 mk_payment_plan.source_no
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `source_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''来源业务单号''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'source_no');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C12 mk_payment_plan.receivable_amount
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `receivable_amount` decimal(14,2) NOT NULL DEFAULT 0.00 COMMENT ''应收金额''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'receivable_amount');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C13 mk_payment_plan.return_amount
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `return_amount` decimal(14,2) NOT NULL DEFAULT 0.00 COMMENT ''退货金额''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'return_amount');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C14 mk_payment_plan.exchange_diff_amount
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `exchange_diff_amount` decimal(14,2) NOT NULL DEFAULT 0.00 COMMENT ''换货差额''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'exchange_diff_amount');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C15 mk_payment_plan.settle_direction
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `settle_direction` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT ''1'' COMMENT ''结算方向：1收款 2退款''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_payment_plan' AND COLUMN_NAME = 'settle_direction');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C16 mk_price_policy.price_locked
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_price_policy` ADD COLUMN `price_locked` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT ''0'' COMMENT ''价格锁定''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_policy' AND COLUMN_NAME = 'price_locked');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C17 mk_rebate_settle.offset_status
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_rebate_settle` ADD COLUMN `offset_status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT ''0'' COMMENT ''冲抵状态（0未冲抵 1部分冲抵 2全部冲抵）''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_rebate_settle' AND COLUMN_NAME = 'offset_status');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C18 mk_rebate_settle.offset_amount
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `mk_rebate_settle` ADD COLUMN `offset_amount` decimal(14,2) NULL DEFAULT 0.00 COMMENT ''已冲抵累计金额''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_rebate_settle' AND COLUMN_NAME = 'offset_amount');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C19 qms_lot_genealogy.customer_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `qms_lot_genealogy` ADD COLUMN `customer_id` bigint NULL COMMENT ''客户ID（发货事件关联）''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'qms_lot_genealogy' AND COLUMN_NAME = 'customer_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C20 qms_lot_genealogy.customer_name
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `qms_lot_genealogy` ADD COLUMN `customer_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''客户名称（发货事件关联）''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'qms_lot_genealogy' AND COLUMN_NAME = 'customer_name');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C21 wms_inbound_order.red_flag
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_inbound_order` ADD COLUMN `red_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT ''0'' COMMENT ''冲红标识（0正常 1红字反冲）''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order' AND COLUMN_NAME = 'red_flag');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C22 wms_inbound_order.red_ref_no
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_inbound_order` ADD COLUMN `red_ref_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''红冲关联单号''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_inbound_order' AND COLUMN_NAME = 'red_ref_no');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C23 wms_material.aux_unit
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_material` ADD COLUMN `aux_unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''辅助计量单位''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'aux_unit');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C24 wms_material.aux_rate
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_material` ADD COLUMN `aux_rate` decimal(18,4) NULL COMMENT ''辅助单位换算率''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'aux_rate');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C25 wms_material.sale_price
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_material` ADD COLUMN `sale_price` decimal(18,2) NULL COMMENT ''商品默认售价''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'sale_price');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C26 wms_material.goods_category_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_material` ADD COLUMN `goods_category_id` bigint NULL COMMENT ''商品分类ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'goods_category_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C27 wms_move_order.from_warehouse_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_move_order` ADD COLUMN `from_warehouse_id` bigint NULL COMMENT ''源仓库ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND COLUMN_NAME = 'from_warehouse_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C28 wms_move_order.to_warehouse_id
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_move_order` ADD COLUMN `to_warehouse_id` bigint NULL COMMENT ''目标仓库ID''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_move_order' AND COLUMN_NAME = 'to_warehouse_id');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C29 wms_outbound_order.red_flag
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT ''0'' COMMENT ''冲红标识（0正常 1红字反冲）''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_flag');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C30 wms_outbound_order.red_ref_no
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_ref_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''红冲关联单号''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order' AND COLUMN_NAME = 'red_ref_no');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C31 wms_outbound_order_detail.material_code
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `material_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''商品编码冗余''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'material_code');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C32 wms_outbound_order_detail.material_name
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `material_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''商品名称冗余''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'material_name');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C33 wms_outbound_order_detail.spec_model
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `spec_model` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''规格型号冗余''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'spec_model');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C34 wms_outbound_order_detail.unit
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `unit` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''计量单位冗余''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_outbound_order_detail' AND COLUMN_NAME = 'unit');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C35 wms_warehouse.enable_location
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_warehouse` ADD COLUMN `enable_location` tinyint(1) NOT NULL DEFAULT 0 COMMENT ''是否启用库位管理：0仓库级 1库位级''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'enable_location');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- 95-C36 wms_warehouse.allow_negative
SET @ddl := (SELECT IF(COUNT(*) = 0, 'ALTER TABLE `wms_warehouse` ADD COLUMN `allow_negative` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT ''负库存策略：1允许 0不允许 空跟随全局''', 'DO 0') FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_warehouse' AND COLUMN_NAME = 'allow_negative');
PREPARE edop_stmt FROM @ddl;
EXECUTE edop_stmt;
DEALLOCATE PREPARE edop_stmt;

-- =====================================================================
-- [99] 升级后自检（只读，PASS/FAIL）
-- =====================================================================

-- 99-01 SEC91_NUMBER_RULE_MK
SELECT 'SEC91_NUMBER_RULE_MK' AS check_item, CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('mk_sale_exchange','mk_red_reverse');

-- 99-02 SEC91_NUMBER_RULE_WMS
SELECT 'SEC91_NUMBER_RULE_WMS' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('wms_outbound_red');

-- 99-03 SEC91_NUMBER_RULE_HR
SELECT 'SEC91_NUMBER_RULE_HR' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('hr_payroll_batch');

-- 99-04 SEC91_NUMBER_RULE_PMS
SELECT 'SEC91_NUMBER_RULE_PMS' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('pms_consumption');

-- 99-05 历史遗留未引用规则已停用（6 条）
SELECT 'SEC92_UNUSED_RULES_DISABLED' AS check_item,
       CASE WHEN COALESCE(SUM(status <> '1'), 0) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code IN ('hr_labor_agreement','hr_organization','hr_position','hr_temp_settlement','pdm_material_apply','qms_supplier_audit');

-- 99-06 版本登记记录
SELECT 'SEC93_DB_VERSION_ROW' AS check_item,
       CASE WHEN COUNT(*) >= 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_db_version WHERE script_version = '20261201_LYJS_R5';
-- 99-07 菜单补齐（25 条）
SELECT 'SEC94_MENU_ROWS' AS check_item, CASE WHEN COUNT(*) = 25 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_menu WHERE menu_id IN (907100,907101,907102,907103,907104,907105,907110,907111,907112,907113,907114,907120,907121,907122,907132,907140,907151,907161,907210,907211,907301,9064627,9064628,9064629,9064630);

-- 99-08 父菜单存在（7 条）
SELECT 'SEC94_MENU_PARENT' AS check_item, CASE WHEN COUNT(*) = 7 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_menu WHERE menu_id IN (2001,4001,4487,4197,9062210,4000,4441);

-- 99-09 admin 授权（25 条）
SELECT 'SEC94_ROLE_MENU' AS check_item, CASE WHEN COUNT(*) = 25 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_role_menu WHERE role_id = 1 AND menu_id IN (907100,907101,907102,907103,907104,907105,907110,907111,907112,907113,907114,907120,907121,907122,907132,907140,907151,907161,907210,907211,907301,9064627,9064628,9064629,9064630);

-- 99-10 结构补齐：21 张缺失业务表已存在
SELECT 'SEC95_TABLE_COUNT' AS check_item,
       CASE WHEN COUNT(*) = 21 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('mk_bid_archive','mk_bid_item','mk_bill_reverse','mk_customer_category','mk_customer_change_log','mk_customer_price','mk_customer_price_log','mk_dealer_profile','mk_dealer_sell_flow','mk_price_role_auth','mk_rebate_offset','mk_sale_exchange','mk_sale_exchange_approve_log','mk_sale_exchange_item','mk_sale_return','mk_sale_return_item','mk_supplier_ap','pms_payment_plan','pms_payment_record','sys_approval_switch','wms_goods_category');

-- 99-11 结构补齐：已有表 36 个缺失字段已存在
SELECT 'SEC95_COLUMN_COUNT' AS check_item,
       CASE WHEN COUNT(*) = 36 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND (TABLE_NAME, COLUMN_NAME) IN (
    ('biz_hr_business_trip','flow_instance_id'),
    ('biz_hr_clock_repair','flow_instance_id'),
    ('biz_hr_leave_request','flow_instance_id'),
    ('biz_hr_outing','flow_instance_id'),
    ('biz_hr_overtime','flow_instance_id'),
    ('mk_customer','category_id'),
    ('mk_order','settle_type'),
    ('mk_order_return_item','material_id'),
    ('mk_order_return_item','stock_in_qty'),
    ('mk_payment_plan','source_type'),
    ('mk_payment_plan','source_no'),
    ('mk_payment_plan','receivable_amount'),
    ('mk_payment_plan','return_amount'),
    ('mk_payment_plan','exchange_diff_amount'),
    ('mk_payment_plan','settle_direction'),
    ('mk_price_policy','price_locked'),
    ('mk_rebate_settle','offset_status'),
    ('mk_rebate_settle','offset_amount'),
    ('qms_lot_genealogy','customer_id'),
    ('qms_lot_genealogy','customer_name'),
    ('wms_inbound_order','red_flag'),
    ('wms_inbound_order','red_ref_no'),
    ('wms_material','aux_unit'),
    ('wms_material','aux_rate'),
    ('wms_material','sale_price'),
    ('wms_material','goods_category_id'),
    ('wms_move_order','from_warehouse_id'),
    ('wms_move_order','to_warehouse_id'),
    ('wms_outbound_order','red_flag'),
    ('wms_outbound_order','red_ref_no'),
    ('wms_outbound_order_detail','material_code'),
    ('wms_outbound_order_detail','material_name'),
    ('wms_outbound_order_detail','spec_model'),
    ('wms_outbound_order_detail','unit'),
    ('wms_warehouse','enable_location'),
    ('wms_warehouse','allow_negative')
  );


SELECT 'UPGRADE_20261201_LYJS_DONE' AS check_item, 'PASS' AS check_result;