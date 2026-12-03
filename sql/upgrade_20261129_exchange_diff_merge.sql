-- 换货差额并入订单收款计划（2026-11-29）
-- 目标库：RUOYI_DWX
-- 口径：净应收 = 应收金额 + 换货差额（正=应收/负=应退） - 退货金额；计划层不跟踪退款是否已执行
-- 幂等：可重复执行

-- ========== 1. 表结构 ==========

-- 1.1 收款计划增加换货差额（有符号）
SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_payment_plan' AND column_name = 'exchange_diff_amount');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_payment_plan ADD COLUMN exchange_diff_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''换货差额（正=应收，负=应退）'' AFTER return_amount', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 1.2 换货单增加订单ID
SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_sale_exchange' AND column_name = 'order_id');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_sale_exchange ADD COLUMN order_id BIGINT NULL COMMENT ''关联订单ID'' AFTER customer_id', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @idx_exists := (SELECT COUNT(*) FROM information_schema.statistics WHERE table_schema = DATABASE() AND table_name = 'mk_sale_exchange' AND index_name = 'idx_exchange_order');
SET @ddl := IF(@idx_exists = 0, 'ALTER TABLE mk_sale_exchange ADD INDEX idx_exchange_order (order_id)', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 1.3 换货单增加已退差额（退款记录仍留在换货单，与退货单一致）
SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_sale_exchange' AND column_name = 'refunded_amount');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_sale_exchange ADD COLUMN refunded_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''已退差额'' AFTER diff_amount', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_sale_exchange' AND column_name = 'refund_date');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_sale_exchange ADD COLUMN refund_date DATE NULL COMMENT ''最近退款日期''', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ========== 2. 历史数据备份（可重复执行，仅首次写入） ==========

CREATE TABLE IF NOT EXISTS mk_payment_plan_exchange_backup_20261129 LIKE mk_payment_plan;
SET @has_backup := (SELECT COUNT(*) FROM mk_payment_plan_exchange_backup_20261129);
INSERT INTO mk_payment_plan_exchange_backup_20261129
SELECT * FROM mk_payment_plan WHERE source_type = 'exchange' AND @has_backup = 0;

CREATE TABLE IF NOT EXISTS mk_payment_record_exchange_backup_20261129 LIKE mk_payment_record;
SET @has_backup := (SELECT COUNT(*) FROM mk_payment_record_exchange_backup_20261129);
INSERT INTO mk_payment_record_exchange_backup_20261129
SELECT r.* FROM mk_payment_record r
INNER JOIN mk_payment_plan p ON p.plan_id = r.plan_id
WHERE p.source_type = 'exchange' AND @has_backup = 0;

-- ========== 3. 回填换货单 order_id（仅唯一匹配的订单号） ==========

UPDATE mk_sale_exchange e
INNER JOIN (
    SELECT order_no, MIN(order_id) AS order_id, COUNT(*) AS cnt
    FROM mk_order WHERE del_flag = '0' GROUP BY order_no HAVING COUNT(*) = 1
) o ON o.order_no = e.order_no COLLATE utf8mb4_general_ci
SET e.order_id = o.order_id
WHERE e.order_id IS NULL;

-- ========== 4. 迁移历史换货结算行 ==========

-- 4.1 换货应收（settle_direction=1）的收款记录转到订单计划，作为订单真实收款
UPDATE mk_payment_record r
INNER JOIN mk_payment_plan p ON p.plan_id = r.plan_id AND p.source_type = 'exchange' AND p.settle_direction = '1'
INNER JOIN mk_sale_exchange e ON e.exchange_no COLLATE utf8mb4_general_ci = p.source_no
INNER JOIN mk_payment_plan op ON op.order_id = e.order_id AND op.plan_id <> p.plan_id
SET r.plan_id = op.plan_id,
    r.contract_id = op.contract_id,
    r.customer_id = op.customer_id;

-- 4.2 换货应退（settle_direction=2）的已退金额累计到换货单
UPDATE mk_sale_exchange e
INNER JOIN mk_payment_plan p ON p.source_type = 'exchange' AND p.settle_direction = '2' AND p.source_no = e.exchange_no COLLATE utf8mb4_general_ci
SET e.refunded_amount = IFNULL(p.actual_amount, 0),
    e.refund_date = (SELECT MAX(r.payment_date) FROM mk_payment_record r WHERE r.plan_id = p.plan_id)
WHERE IFNULL(p.actual_amount, 0) > 0;

-- 4.3 清理换货应退的历史回款记录（已备份，金额已转记到换货单）
DELETE r FROM mk_payment_record r
INNER JOIN mk_payment_plan p ON p.plan_id = r.plan_id
WHERE p.source_type = 'exchange' AND p.settle_direction = '2';

-- 4.4 删除已无关联记录的换货结算行
DELETE p FROM mk_payment_plan p
LEFT JOIN mk_payment_record r ON r.plan_id = p.plan_id
WHERE p.source_type = 'exchange' AND r.record_id IS NULL;

-- ========== 5. 按订单重算 ==========

-- 5.1 订单计划实收金额按已确认回款记录重算
UPDATE mk_payment_plan p
SET p.actual_amount = (
    SELECT IFNULL(SUM(CASE WHEN r.confirm_status = '1' THEN r.this_amount ELSE 0 END), 0)
    FROM mk_payment_record r WHERE r.plan_id = p.plan_id
)
WHERE p.order_id IS NOT NULL;

-- 5.2 换货差额 = 该订单已完成且未冲红的换货单差额合计
UPDATE mk_payment_plan p
SET p.exchange_diff_amount = IFNULL((
    SELECT SUM(e.diff_amount) FROM mk_sale_exchange e
    WHERE e.order_id = p.order_id AND e.del_flag = '0'
      AND e.status = '3' AND e.is_reversed = '0'
), 0)
WHERE p.order_id IS NOT NULL;

-- 5.3 按新口径重算回款状态
UPDATE mk_payment_plan
SET payment_status = CASE
        WHEN IFNULL(receivable_amount, plan_amount) + IFNULL(exchange_diff_amount, 0) - IFNULL(return_amount, 0) <= 0 THEN '1'
        WHEN IFNULL(actual_amount, 0) <= 0 THEN '0'
        WHEN IFNULL(actual_amount, 0) >= IFNULL(receivable_amount, plan_amount) + IFNULL(exchange_diff_amount, 0) - IFNULL(return_amount, 0) THEN '1'
        ELSE '3'
    END
WHERE order_id IS NOT NULL;
