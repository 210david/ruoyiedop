-- =====================================================================
-- EDOP YHNY 生产库升级脚本（2026-12-01，增量）
-- 目标库：edop_yhny（后端 84 / 前端 8084）
-- 前置  ：upgrade_20261124_all.sql 已执行（2026-11-24 基线）
-- 幂等  ：可重复执行，第二遍不新增任何数据、不报错，不删业务表
-- 用法  ：mysql -uroot -p --default-character-set=utf8mb4 edop_yhny < upgrade_20261201_all.sql
--         或直接运行同目录 run_upgrade_20261201_yhny.bat（自动备份→执行→自检）
-- 组成  ：[91] 编号规则补齐（代码 generateNumber 已调用但库中缺失，缺失即抛异常）
--         [99] 升级后自检（PASS/FAIL）
-- 说明  ：仅补配置数据，不改表结构；营销管理列表只受 module='mk' 影响
-- 注意  ：执行后重启后端（编号规则有本地缓存）
-- =====================================================================

SET NAMES utf8mb4;

-- 版本标识（升级脚本会校验此项，防止服务器上用了旧版 SQL）
SELECT 'SCRIPT_VERSION 20261201_YHNY_R2' AS script_version;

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
SELECT 'UPGRADE_20261201_YHNY_DONE' AS check_item, 'PASS' AS check_result;
