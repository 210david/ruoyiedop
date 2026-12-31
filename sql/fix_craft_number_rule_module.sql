-- =====================================================================
-- 修复：工艺设计模块「编码规则」页面看不到任何编码规则
-- ---------------------------------------------------------------------
-- 原因：工艺设计目录(20000)下的「编码规则」菜单按 ?module=pdm_craft 过滤，
--       但工艺路线(pdm_routing)/参数模板(pdm_ptpl)/工艺档案(pdm_craft)
--       三条规则播种时 module 写成了 'pdm'，导致页面查不到。
-- 修复：把这三条工艺设计专属规则的 module 统一改为 'pdm_craft'。
--       （pdm_craft 若不存在则补充播种，幂等可重复执行）
-- =====================================================================

-- 一、纠正已有规则的模块归属
UPDATE mk_number_rule SET module = 'pdm_craft' WHERE rule_code IN ('pdm_routing', 'pdm_ptpl', 'pdm_craft');

-- 二、pdm_craft（工艺档案编号 GY）缺失时补种
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, current_date_str, connector, status, create_by, create_time, remark)
SELECT 'pdm_craft', 'pdm_craft', '工艺档案编号', 'GY', 'yyyyMMdd', '1', 8, 1, 1, 0, '', '', '0', 'admin', sysdate(), '工艺档案编号，每日重置（seq_length=8 兼容历史 GY+yyyyMMdd+4位 序号）' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='pdm_craft');

UPDATE mk_number_rule SET module = 'pdm_craft' WHERE rule_code = 'pdm_craft' AND module <> 'pdm_craft';

-- 三、复核
SELECT rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, status FROM mk_number_rule WHERE rule_code IN ('pdm_craft','pdm_routing','pdm_ptpl');
