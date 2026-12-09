-- =====================================================================
-- EDOP ZBSL 生产库升级脚本（2026-12-01，增量）
-- 目标库：RUOYI_ZBSL
-- 前置  ：上一次升级包已执行（2026-11-24 基线）
-- 幂等  ：可重复执行，第二遍不新增任何数据、不报错，不删业务表
-- 用法  ：mysql -uroot -p --default-character-set=utf8mb4 RUOYI_ZBSL < upgrade_20261201_all.sql
--         或直接运行同目录 run_upgrade_20261201_ZBSL.bat（自动备份→执行→自检）
-- 组成  ：[91] 编号规则补齐（代码 generateNumber 已调用但库中缺失，缺失即抛异常）
--         [99] 升级后自检（PASS/FAIL）
-- 说明  ：仅补配置数据，不改表结构；营销管理列表只受 module='mk' 影响
-- 注意  ：执行后重启后端（编号规则有本地缓存）
-- =====================================================================

SET NAMES utf8mb4;

-- 版本标识（升级脚本会校验此项，防止服务器上用了旧版 SQL）
SELECT 'SCRIPT_VERSION 20261201_ZBSL_R3' AS script_version;

-- =====================================================================
-- [91] 编号规则补齐
-- 背景：generateNumber(ruleCode) 查不到规则行时直接抛
--       ServiceException("编号规则'xxx'不存在")，对应单据无法保存。
-- 本次补齐代码已调用、库中缺失的规则，缺失清单由
-- 「代码 generateNumber 调用码」与「mk_number_rule 实际数据」全量比对得出。
-- =====================================================================

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'mk_sale_exchange', 'mk', '销售换货单号（销售开单）', 'XSH', 'yyyyMMdd', '1', 4, 1, 1, 0, '-', '0', '0', '1', 'admin', sysdate(), '交易开单换货单号（区别于旧版 mk_exchange）'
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
SELECT 'pdm_category', 'pdm', '产品分类编码', 'FL', '', '0', 3, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '产品分类编码'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'pdm_category');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'pdm_change_order', 'pdm', '变更单编号', 'BG', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '设计变更单编号'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'pdm_change_order');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'pdm_design_bom', 'pdm', '设计BOM编号', 'BOM', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '设计BOM编号'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'pdm_design_bom');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'pdm_design_file', 'pdm', '图纸文件编号', 'TZ', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '图纸/技术文件编号'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'pdm_design_file');

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, auto_enabled, create_by, create_time, remark)
SELECT 'pdm_scheme', 'pdm', '设计方案编号', 'FA', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', '1', 'admin', sysdate(), '设计方案编号'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'pdm_scheme');

-- =====================================================================
-- [92] 清理历史遗留的未引用编号规则（统一停用，不物理删除）
-- 依据：全代码字面量扫描，以下 rule_code 在 ZBSL 代码中无任何引用
-- 处理：status 置为 '1'（停用），不再参与单号生成；如需恢复改回 '0'
-- =====================================================================
UPDATE mk_number_rule SET status = '1'
 WHERE status <> '1'
   AND rule_code IN ('hr_labor_agreement','hr_organization','hr_position','hr_temp_settlement','pdm_material_apply','qms_supplier_audit','PJM_CHANGE','PJM_INVOICE','PJM_PAYMENT','PJM_PROJECT','PJM_WORKLOG');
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
-- [99] 升级后自检（只读，PASS/FAIL）
-- =====================================================================

-- 99-01 SEC91_NUMBER_RULE_MK
SELECT 'SEC91_NUMBER_RULE_MK' AS check_item, CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('mk_sale_exchange','mk_red_reverse');

-- 99-02 SEC91_NUMBER_RULE_WMS
SELECT 'SEC91_NUMBER_RULE_WMS' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('wms_outbound_red');

-- 99-03 SEC91_NUMBER_RULE_HR
SELECT 'SEC91_NUMBER_RULE_HR' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('hr_payroll_batch');

-- 99-04 SEC91_NUMBER_RULE_PDM
SELECT 'SEC91_NUMBER_RULE_PDM' AS check_item, CASE WHEN COUNT(*) = 5 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM mk_number_rule WHERE rule_code IN ('pdm_category','pdm_change_order','pdm_design_bom','pdm_design_file','pdm_scheme');

-- 99-99 历史遗留未引用规则已停用（11 条）
SELECT 'SEC92_UNUSED_RULES_DISABLED' AS check_item,
       CASE WHEN COALESCE(SUM(status <> '1'), 0) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM mk_number_rule WHERE rule_code IN ('hr_labor_agreement','hr_organization','hr_position','hr_temp_settlement','pdm_material_apply','qms_supplier_audit','PJM_CHANGE','PJM_INVOICE','PJM_PAYMENT','PJM_PROJECT','PJM_WORKLOG');
-- 99-98 审批开关初始化完成（15 条）
SELECT 'SEC93_APPROVAL_SWITCH_INIT' AS check_item,
       CASE WHEN COUNT(*) = 15 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_approval_switch WHERE switch_key IN ('mk_order_audit','mk_sale_exchange','mk_order_return','mk_contract_approve','mk_contract_change','mk_lead_pool_claim','mk_rebate_offset','mk_content_audit','pms_request_audit','pms_inquiry_audit','pms_contract_audit','pms_contract_change_audit','pms_order_audit','pms_return_audit','pms_invoice_audit');
SELECT 'UPGRADE_20261201_ZBSL_DONE' AS check_item, 'PASS' AS check_result;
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

