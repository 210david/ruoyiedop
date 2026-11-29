-- 采购订单 付款方式/结算方式 字典互换后的列注释同步（仅注释，无数据变更；列定义与原库一致 varchar(20) DEFAULT '0'）
ALTER TABLE pms_purchase_order MODIFY COLUMN payment_method VARCHAR(20) DEFAULT '0' COMMENT '付款方式（字典 wms_settlement_type：0=银行转账 1=承兑汇票 2=现金）';
ALTER TABLE pms_purchase_order MODIFY COLUMN settlement_type VARCHAR(20) DEFAULT '0' COMMENT '结算方式（字典 wms_payment_method：0=现结 1=月结 2=预付）';
