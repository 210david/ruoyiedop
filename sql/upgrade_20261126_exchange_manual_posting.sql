-- 销售换货：审批通过不再自动过账，改为列表「一键出入库」手动触发
-- 增加过账标记，历史已过账单据（status=1）直接标记为已过账，避免重复扣库

SET @col_exists = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange' AND COLUMN_NAME = 'stock_done'
);
SET @sql = IF(@col_exists = 0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN stock_done char(1) DEFAULT ''0'' COMMENT ''是否已过账出入库 0否 1是''',
  'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 旧逻辑下 status=1 的单据审批时已自动过账，统一标记为已过账
UPDATE mk_sale_exchange SET stock_done = '1' WHERE status = '1' AND (stock_done IS NULL OR stock_done <> '1');
