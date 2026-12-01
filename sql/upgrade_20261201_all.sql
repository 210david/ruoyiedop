-- =====================================================================
-- EDOP YDDF 生产库升级脚本（2026-12-01，增量）
-- 目标库：RUOYI_YDDF
-- 前置  ：上一次升级包已执行（2026-11-24 基线）
-- 幂等  ：可重复执行，第二遍不新增任何数据、不报错，不删业务表
-- 用法  ：mysql -uroot -p --default-character-set=utf8mb4 RUOYI_YDDF < upgrade_20261201_all.sql
--         或直接运行同目录 run_upgrade_20261201_yddf.bat（自动备份→执行→自检）
-- 组成  ：[91] 编号规则补齐（代码 generateNumber 已调用但库中缺失，缺失即抛异常）
--         [99] 升级后自检（PASS/FAIL）
-- 说明  ：仅补配置数据，不改表结构；营销管理列表只受 module='mk' 影响
-- 注意  ：执行后重启后端（编号规则有本地缓存）
-- =====================================================================

SET NAMES utf8mb4;

-- 版本标识（升级脚本会校验此项，防止服务器上用了旧版 SQL）
SELECT 'SCRIPT_VERSION 20261201_YDDF_R2' AS script_version;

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
-- 依据：全代码字面量扫描，以下 rule_code 在 YDDF 代码中无任何引用
-- 处理：status 置为 '1'（停用），不再参与单号生成；如需恢复改回 '0'
-- =====================================================================
UPDATE mk_number_rule SET status = '1'
 WHERE status <> '1'
   AND rule_code IN ('hr_labor_agreement','hr_organization','hr_position','hr_temp_settlement','pdm_material_apply','qms_supplier_audit','PJM_CHANGE','PJM_INVOICE','PJM_PAYMENT','PJM_PROJECT','PJM_WORKLOG');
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
SELECT 'UPGRADE_20261201_YDDF_DONE' AS check_item, 'PASS' AS check_result;