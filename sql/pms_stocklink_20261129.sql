-- ============================================================
-- 采购一键入库/退货一键出库 + 付款管理退货冲减联动（2026-11-29）
-- 1) pms_payment_plan 增加 return_amount（退货冲减金额）
-- 2) 存量数据回填：按有效退货单（已审批2/已退货3）汇总
-- 幂等：可重复执行
-- ============================================================
USE RUOYI_DWX;

-- 1. 加列（不存在时才加）
SET @col_exists := (SELECT COUNT(1) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pms_payment_plan' AND COLUMN_NAME = 'return_amount');
SET @ddl := IF(@col_exists = 0,
    'ALTER TABLE pms_payment_plan ADD COLUMN return_amount decimal(18,2) DEFAULT 0.00 COMMENT ''退货冲减金额（有效退货单汇总）'' AFTER plan_amount',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2. 存量回填（按采购订单汇总有效退货单金额）
UPDATE pms_payment_plan p
SET p.return_amount = (
    SELECT IFNULL(SUM(r.total_amount), 0)
    FROM pms_return r
    WHERE r.order_id = p.order_id AND r.del_flag = '0' AND r.status IN ('2', '3')
)
WHERE EXISTS (
    SELECT 1 FROM pms_return r2
    WHERE r2.order_id = p.order_id AND r2.del_flag = '0' AND r2.status IN ('2', '3')
);

-- 3. 存量付款状态按净应付口径刷新（有退货冲减的计划）
UPDATE pms_payment_plan
SET payment_status = CASE
        WHEN plan_amount - IFNULL(return_amount, 0) <= 0 THEN '1'
        WHEN IFNULL(actual_amount, 0) <= 0 THEN '0'
        WHEN IFNULL(actual_amount, 0) >= plan_amount - IFNULL(return_amount, 0) THEN '1'
        ELSE '3'
    END
WHERE IFNULL(return_amount, 0) > 0;

-- 验证
SELECT plan_id, order_no, plan_amount, return_amount, actual_amount, payment_status
FROM pms_payment_plan WHERE IFNULL(return_amount, 0) > 0 LIMIT 10;
