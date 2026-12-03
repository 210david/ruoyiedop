-- 2026-11-29 付款/结算字典全站统一（新约定：付款方式=支付途径 wms_settlement_type/marketing_payment_method，结算方式=账期类 wms_payment_method）

-- 1) wms_supplier：付款方式/结算方式 两列值互换（仅首次执行生效，防止二次执行换回旧值）
SET @need_swap := (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_supplier' AND COLUMN_NAME = 'payment_method'
      AND (COLUMN_COMMENT IS NULL OR COLUMN_COMMENT NOT LIKE '%wms_settlement_type%'));
UPDATE wms_supplier w
JOIN (SELECT supplier_id, payment_method pm, settlement_type st FROM wms_supplier) x ON w.supplier_id = x.supplier_id
SET w.payment_method = IF(@need_swap = 1, x.st, x.pm),
    w.settlement_type = IF(@need_swap = 1, x.pm, x.st);

-- 2) 列注释同步
ALTER TABLE wms_supplier MODIFY COLUMN payment_method VARCHAR(20) DEFAULT '0' COMMENT '付款方式（字典 wms_settlement_type：0=银行转账 1=承兑汇票 2=现金）';
ALTER TABLE wms_supplier MODIFY COLUMN settlement_type VARCHAR(20) DEFAULT '0' COMMENT '结算方式（字典 wms_payment_method：0=现结 1=月结 2=预付）';
ALTER TABLE pms_invoice_payment MODIFY COLUMN payment_method VARCHAR(20) DEFAULT '0' COMMENT '付款方式（字典 marketing_payment_method：0=银行转账 1=承兑汇票 2=现金 3=其他）';
ALTER TABLE pms_invoice MODIFY COLUMN payment_method VARCHAR(20) DEFAULT '0' COMMENT '付款方式（字典 marketing_payment_method：0=银行转账 1=承兑汇票 2=现金 3=其他）';
