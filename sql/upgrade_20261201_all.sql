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
--         [99] 升级后自检（PASS/FAIL）
-- 说明  ：仅补配置数据，不改表结构；营销管理列表只受 module='mk' 影响
-- 注意  ：执行后重启后端（编号规则有本地缓存）
-- =====================================================================

SET NAMES utf8mb4;

-- 版本标识（升级脚本会校验此项，防止服务器上用了旧版 SQL）
SELECT 'SCRIPT_VERSION 20261201_LYJS_R4' AS script_version;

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
SELECT 'upgrade_20261201_all.sql', '20261201_LYJS_R4', NULL, USER() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_db_version WHERE script_version = '20261201_LYJS_R4');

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
FROM sys_db_version WHERE script_version = '20261201_LYJS_R4';
-- 99-07 菜单补齐（25 条）
SELECT 'SEC94_MENU_ROWS' AS check_item, CASE WHEN COUNT(*) = 25 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_menu WHERE menu_id IN (907100,907101,907102,907103,907104,907105,907110,907111,907112,907113,907114,907120,907121,907122,907132,907140,907151,907161,907210,907211,907301,9064627,9064628,9064629,9064630);

-- 99-08 父菜单存在（7 条）
SELECT 'SEC94_MENU_PARENT' AS check_item, CASE WHEN COUNT(*) = 7 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_menu WHERE menu_id IN (2001,4001,4487,4197,9062210,4000,4441);

-- 99-09 admin 授权（25 条）
SELECT 'SEC94_ROLE_MENU' AS check_item, CASE WHEN COUNT(*) = 25 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM sys_role_menu WHERE role_id = 1 AND menu_id IN (907100,907101,907102,907103,907104,907105,907110,907111,907112,907113,907114,907120,907121,907122,907132,907140,907151,907161,907210,907211,907301,9064627,9064628,9064629,9064630);

SELECT 'UPGRADE_20261201_LYJS_DONE' AS check_item, 'PASS' AS check_result;
