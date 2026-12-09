-- 中博塑料品牌化与授权初始化
UPDATE `sys_dept` SET dept_name = '宣威市中博塑料有限公司' WHERE dept_id = 100;

UPDATE `sys_config` SET config_value = '中博塑料数字化运营平台' WHERE config_id = 171 AND config_key = 'sys.home.systemName';

UPDATE `sys_config` SET config_value = '{
  "customer": "宣威市中博塑料有限公司",
  "product": "EDOP ZBSL",
  "machine": "D52EE7528B31BB34",
  "maxUsers": 500,
  "issuedAt": "2026-12-09",
  "expireAt": "2099-12-31",
  "sign": "bNGmLBokMJ9vizx5fsSXppfFwtjGMbfcp5+Zd2ZfILpYHCp8tOi4jphBBMha1eqAuCxYInN5vvcSFKL2DzhbkL94NHJ5NFf0sGq1y03UodhpIOIzOylJzU+7MNIBCdEK63ZUaTON7SXjeK8nOok5CjNJLpRs9Ot+1H6egxyoNFruRazWeyTCdK/kvfFaipT2Jn2MvdxwjDv9filrtwSu8lckMpHJ5/zri+0VNXZpGK5txKHBcTz/wcYKiWVKdhmVs7/UJtFXak/XIej+ghCPbbdB0mrpftBTxcUTX+5ANzVcu6zXpfVUP/AgSAqjGy5vxTv1xN5cc/bsEsrAgjKaZw=="
}' WHERE config_id = 173 AND config_key = 'system.license.data';

SELECT 'BRAND_DB_CHECK' AS check_item, IF((SELECT dept_name FROM sys_dept WHERE dept_id=100)='宣威市中博塑料有限公司' AND (SELECT config_value FROM sys_config WHERE config_id=171)='中博塑料数字化运营平台' AND (SELECT JSON_UNQUOTE(JSON_EXTRACT(config_value, '$.customer')) FROM sys_config WHERE config_id=173)='宣威市中博塑料有限公司', 'PASS', 'FAIL') AS check_result;
