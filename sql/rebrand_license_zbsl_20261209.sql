-- 中博塑料品牌化与授权初始化
UPDATE `sys_dept` SET dept_name = '中博塑料' WHERE dept_id = 100 AND dept_name = '云南云淀淀粉有限公司';

UPDATE `sys_config` SET config_value = '中博塑料数字化运营平台' WHERE config_id = 171 AND config_key = 'sys.home.systemName';

UPDATE `sys_config` SET config_value = '{
  "customer": "中博塑料",
  "product": "EDOP ZBSL",
  "machine": "D52EE7528B31BB34",
  "maxUsers": 500,
  "issuedAt": "2026-12-09",
  "expireAt": "2099-12-31",
  "sign": "DNSuTe2tTR8WoMmaQIz2V3+9IQncTmLOk4GRvo85OsMnxj9kCw1UpcC5fC3xkxuZlKgqK5PDw6lKFQsd7d6xJhh9bHJXDaMGG4tlLzlzaAO8SEPIZiUMqFAltTRY73lu0MteGVZrLVEOdWDmfgiwK9uG+dtaxDYyDfyQ4NEpv8EHHDaefyNVyNHNrrbYUXXwkbRMCu3VKiCKRvta59f29Pff4IKD/ElPIdYesvuJbJc9Yl0m5j2Vmp8ajuNPHn32glFLuFe1pxKDeiDKm+2fgMA39bsYLnFu4MJsHsYWgmgfPvhFnzKCJzivlHxuoBprzl3UVXHbIk0IpukYFMeDBA=="
}' WHERE config_id = 173 AND config_key = 'system.license.data';

SELECT 'BRAND_DB_CHECK' AS check_item, IF((SELECT dept_name FROM sys_dept WHERE dept_id=100)='中博塑料' AND (SELECT config_value FROM sys_config WHERE config_id=171)='中博塑料数字化运营平台' AND (SELECT JSON_UNQUOTE(JSON_EXTRACT(config_value, '$.customer')) FROM sys_config WHERE config_id=173)='中博塑料', 'PASS', 'FAIL') AS check_result;
