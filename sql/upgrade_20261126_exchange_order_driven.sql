-- 2026-11-26 销售换货改造：订单驱动换货 + 草稿/提交两步流程
-- 1) 换货单关联原订单号（选订单带出客户与换出明细）
-- 2) status 语义扩展：0=草稿 1=已完成（原默认 1，兼容历史数据）
SET @sql := IF(
  (SELECT COUNT(*) FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange' AND COLUMN_NAME = 'order_no') = 0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN order_no varchar(32) DEFAULT NULL COMMENT ''关联原销售订单号'' AFTER customer_id',
  'SELECT 1'
);
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 幂等自检
SELECT COLUMN_NAME, COLUMN_TYPE FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_sale_exchange' AND COLUMN_NAME = 'order_no';
