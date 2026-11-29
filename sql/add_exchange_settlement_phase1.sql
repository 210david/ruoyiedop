-- 换货差额结算 Phase 1
-- 回款计划增加来源与结算方向：换货差额一键换货后生成待收/待退条目
ALTER TABLE mk_payment_plan
    ADD COLUMN source_type VARCHAR(20) NOT NULL DEFAULT 'order' COMMENT '来源类型：order订单 exchange换货' AFTER overdue_flag,
    ADD COLUMN source_no VARCHAR(64) DEFAULT NULL COMMENT '来源业务单号' AFTER source_type,
    ADD COLUMN settle_direction CHAR(1) NOT NULL DEFAULT '1' COMMENT '结算方向：1收款 2退款' AFTER source_no;

CREATE INDEX idx_mk_payment_plan_source ON mk_payment_plan (source_type, source_no);
