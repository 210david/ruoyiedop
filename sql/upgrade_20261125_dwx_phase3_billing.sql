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
