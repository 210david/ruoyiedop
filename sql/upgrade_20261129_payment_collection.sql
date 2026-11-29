-- 收款管理改造（2026-11-29）
-- 目标库：RUOYI_DWX
-- 幂等：可重复执行

-- 1. 回款计划增加应收金额、退货金额
SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_payment_plan' AND column_name = 'receivable_amount');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_payment_plan ADD COLUMN receivable_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''应收金额'' AFTER plan_amount', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'mk_payment_plan' AND column_name = 'return_amount');
SET @ddl := IF(@col_exists = 0, 'ALTER TABLE mk_payment_plan ADD COLUMN return_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''退货金额（订单退货审核通过后自动更新）'' AFTER receivable_amount', 'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2. 存量计划回填：应收金额默认等于计划金额
UPDATE mk_payment_plan SET receivable_amount = plan_amount WHERE receivable_amount = 0 AND plan_amount <> 0;

-- 3. 存量计划回填：退货金额取订单已审核/已退款退货单合计
UPDATE mk_payment_plan p
SET p.return_amount = (
    SELECT IFNULL(SUM(r.return_amount), 0)
    FROM mk_order_return r
    WHERE r.order_id = p.order_id AND r.del_flag = '0' AND r.return_status IN ('1', '3')
)
WHERE p.order_id IS NOT NULL;

-- 4. 菜单：回款管理 -> 收款管理
UPDATE sys_menu SET menu_name = '收款管理' WHERE menu_id = 4110 AND menu_name = '回款管理';
