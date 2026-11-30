-- =============================================================
-- 升级脚本：统一库存策略（负库存政策）
-- 日期：2026-11-30
-- 说明：
--   1. 新增全局参数 wms.stock.allowNegative，统一控制 WMS 仓储、
--      营销销售开单/换货、采购退货等所有出库扣减是否允许负库存；
--      value=1 允许（库存不足扣成负数，先出库后补货），0 不允许（严格拦截）。
--   2. 仓库表新增 allow_negative 列，支持按仓库覆盖全局策略：
--      1=允许，0=不允许，NULL/空=跟随全局参数。
--   3. 历史参数 mk.stock.checkStock 已废弃并清理：判定逻辑不再读取该参数，
--      sys_config 中的存量记录一并删除（见下方第 3 步）。
--   4. 默认全局值为 1（允许），与改造前营销/采购“先出货后补货”的
--      业务现状保持一致，不阻断存量操作；如需严格管控改为 0 即可。
--   5. 控制时点：草稿不校验，仅在提交/审核/过账等实际扣减库存时校验；
--      移库/调拨属于库存位置调整，始终严格校验，不受本参数影响。
--
-- 幂等：字段已存在跳过；配置项已存在跳过；可重复执行。
-- 目标库：RUOYI_DWX
-- =============================================================

-- 1. 仓库表新增负库存策略列（幂等）
SET @col_exists := (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'wms_warehouse'
      AND COLUMN_NAME = 'allow_negative'
);
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE `wms_warehouse` ADD COLUMN `allow_negative` CHAR(1) NULL DEFAULT NULL COMMENT ''负库存策略：1允许 0不允许 空跟随全局'' AFTER `enable_location`',
    'SELECT 1');
PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. 新增全局负库存参数（幂等）
INSERT INTO `sys_config`
    (`config_name`, `config_key`, `config_value`, `config_type`, `remark`, `create_by`, `create_time`)
SELECT '库存政策-允许负库存', 'wms.stock.allowNegative', '1', 'N',
       '1=允许负库存（库存不足扣成负数，先出库后补货），0=不允许（严格校验拦截）；仓库表 allow_negative 可按仓库覆盖',
       'admin', sysdate()
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_config` WHERE `config_key` = 'wms.stock.allowNegative'
);

-- 3. 清理历史库存校验参数（幂等）
DELETE FROM `sys_config` WHERE `config_key` = 'mk.stock.checkStock';

-- 4. 自检
SELECT 'wms_warehouse.allow_negative' AS check_item,
       CASE WHEN COUNT(*) > 0 THEN 'PASS' ELSE 'FAIL' END AS result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'wms_warehouse'
  AND COLUMN_NAME = 'allow_negative';

SELECT 'sys_config.wms.stock.allowNegative' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS result
FROM `sys_config`
WHERE `config_key` = 'wms.stock.allowNegative';

SELECT 'sys_config.mk.stock.checkStock 已清理' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS result
FROM `sys_config`
WHERE `config_key` = 'mk.stock.checkStock';

-- 回退语句（按需手工执行）
-- ALTER TABLE `wms_warehouse` DROP COLUMN `allow_negative`;
-- DELETE FROM `sys_config` WHERE `config_key` = 'wms.stock.allowNegative';
-- INSERT INTO `sys_config` (`config_name`, `config_key`, `config_value`, `config_type`, `remark`, `create_by`, `create_time`)
-- SELECT '库存政策-严格校验库存（旧版兼容）', 'mk.stock.checkStock', 'false', 'N',
--        '历史参数，已被 wms.stock.allowNegative 取代', 'admin', sysdate()
-- WHERE NOT EXISTS (SELECT 1 FROM `sys_config` WHERE `config_key` = 'mk.stock.checkStock');
