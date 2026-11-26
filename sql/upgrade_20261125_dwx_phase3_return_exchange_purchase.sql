-- ============================================================
-- 滇味鲜系统改造 - 阶段3续：退货/换货/进货单（一步式）
--   1. mk_sale_return 销售退货单（录单即入库）
--   2. mk_sale_exchange 销售换货单（换出出库+换入入库）
--   3. mk_purchase_billing 进货单（开单即入库，价写回最新进价）
-- 全部幂等。
-- ============================================================

-- 1. 销售退货单
CREATE TABLE IF NOT EXISTS mk_sale_return (
    return_id      BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '退货单ID',
    return_no      VARCHAR(32)    NOT NULL                 COMMENT '退货单号（XT-）',
    customer_id    BIGINT         NOT NULL                 COMMENT '客户ID',
    warehouse_id   BIGINT         NOT NULL                 COMMENT '收货仓库ID（成品库）',
    return_amount  DECIMAL(14,2)  DEFAULT 0                COMMENT '退货总金额',
    return_reason  VARCHAR(500)                            COMMENT '退货原因/摘要',
    settle_status  CHAR(1)        DEFAULT '0'              COMMENT '结算状态（0待结算 1已现结 2已冲抵往来）',
    status         CHAR(1)        DEFAULT '1'              COMMENT '状态（1已完成，一步式）',
    is_reversed    CHAR(1)        DEFAULT '0'              COMMENT '是否已冲红（0否 1是）',
    del_flag       CHAR(1)        DEFAULT '0'              COMMENT '删除标志',
    create_by      VARCHAR(64)    DEFAULT ''               COMMENT '制单人',
    create_time    DATETIME                                COMMENT '录单时间',
    update_by      VARCHAR(64)    DEFAULT '',
    update_time    DATETIME,
    remark         VARCHAR(500)                            COMMENT '备注',
    PRIMARY KEY (return_id),
    UNIQUE KEY uk_sale_return_no (return_no),
    KEY idx_sale_return_cust (customer_id),
    KEY idx_sale_return_time (create_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售退货单（一步式入库）';

CREATE TABLE IF NOT EXISTS mk_sale_return_item (
    item_id      BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '明细ID',
    return_id    BIGINT        NOT NULL                 COMMENT '退货单ID',
    material_id  BIGINT        NOT NULL                 COMMENT '物料ID',
    quantity     INT           NOT NULL                 COMMENT '退货数量',
    unit_price   DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '退货单价',
    subtotal     DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '小计',
    is_fee       CHAR(1)       DEFAULT '0'              COMMENT '费用行（0商品行 1费用行如运费，不参与库存）',
    fee_name     VARCHAR(100)                           COMMENT '费用名称（费用行使用，如：运费）',
    remark       VARCHAR(500),
    PRIMARY KEY (item_id),
    KEY idx_sri_return (return_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售退货明细';

-- 2. 销售换货单
CREATE TABLE IF NOT EXISTS mk_sale_exchange (
    exchange_id    BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '换货单ID',
    exchange_no    VARCHAR(32)    NOT NULL                 COMMENT '换货单号（XSH-）',
    customer_id    BIGINT         NOT NULL                 COMMENT '客户ID',
    out_warehouse_id  BIGINT      NOT NULL                 COMMENT '换出仓库ID',
    in_warehouse_id   BIGINT      NOT NULL                 COMMENT '换入仓库ID',
    out_amount     DECIMAL(14,2)  DEFAULT 0                COMMENT '换出金额合计',
    in_amount      DECIMAL(14,2)  DEFAULT 0                COMMENT '换入金额合计',
    diff_amount    DECIMAL(14,2)  DEFAULT 0                COMMENT '换货差额（换出-换入，正数应收/负数应付）',
    summary        VARCHAR(500)                            COMMENT '摘要',
    status         CHAR(1)        DEFAULT '1'              COMMENT '状态（1已完成）',
    is_reversed    CHAR(1)        DEFAULT '0'              COMMENT '是否已冲红',
    del_flag       CHAR(1)        DEFAULT '0',
    create_by      VARCHAR(64)    DEFAULT '',
    create_time    DATETIME,
    update_by      VARCHAR(64)    DEFAULT '',
    update_time    DATETIME,
    remark         VARCHAR(500),
    PRIMARY KEY (exchange_id),
    UNIQUE KEY uk_sale_exchange_no (exchange_no),
    KEY idx_exchange_cust (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售换货单（换出出库+换入入库）';

CREATE TABLE IF NOT EXISTS mk_sale_exchange_item (
    item_id      BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '明细ID',
    exchange_id  BIGINT        NOT NULL                 COMMENT '换货单ID',
    direction    CHAR(1)       NOT NULL                 COMMENT '方向（0换出 1换入）',
    material_id  BIGINT        NOT NULL                 COMMENT '物料ID',
    quantity     INT           NOT NULL                 COMMENT '数量',
    unit_price   DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '单价',
    subtotal     DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '小计',
    remark       VARCHAR(500),
    PRIMARY KEY (item_id),
    KEY idx_sei_exchange (exchange_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售换货明细';

-- 3. 进货单
CREATE TABLE IF NOT EXISTS mk_purchase_billing (
    bill_id        BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '进货单ID',
    bill_no        VARCHAR(32)    NOT NULL                 COMMENT '进货单号（JH-）',
    supplier_id    BIGINT                                  COMMENT '供应商ID（wms_supplier）',
    supplier_name  VARCHAR(200)                            COMMENT '供货单位名称',
    warehouse_id   BIGINT         NOT NULL                 COMMENT '收货仓库ID',
    total_amount   DECIMAL(14,2)  DEFAULT 0                COMMENT '进货总金额',
    pay_account    VARCHAR(100)                            COMMENT '付款账户',
    pay_amount     DECIMAL(14,2)  DEFAULT 0                COMMENT '付款金额',
    discount_amount DECIMAL(14,2) DEFAULT 0               COMMENT '优惠金额',
    summary        VARCHAR(500)                            COMMENT '摘要',
    status         CHAR(1)        DEFAULT '1'              COMMENT '状态（1已完成，一步式入库）',
    is_reversed    CHAR(1)        DEFAULT '0'              COMMENT '是否已冲红',
    del_flag       CHAR(1)        DEFAULT '0',
    create_by      VARCHAR(64)    DEFAULT '',
    create_time    DATETIME,
    update_by      VARCHAR(64)    DEFAULT '',
    update_time    DATETIME,
    remark         VARCHAR(500),
    PRIMARY KEY (bill_id),
    UNIQUE KEY uk_purchase_bill_no (bill_no),
    KEY idx_purchase_supplier (supplier_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='进货单（开单即入库）';

CREATE TABLE IF NOT EXISTS mk_purchase_billing_item (
    item_id      BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '明细ID',
    bill_id      BIGINT        NOT NULL                 COMMENT '进货单ID',
    material_id  BIGINT        NOT NULL                 COMMENT '物料ID',
    quantity     INT           NOT NULL                 COMMENT '进货数量',
    unit_price   DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '进货单价（保存后回写物料最新进价）',
    subtotal     DECIMAL(14,2) NOT NULL DEFAULT 0       COMMENT '小计',
    remark       VARCHAR(500),
    PRIMARY KEY (item_id),
    KEY idx_pbi_bill (bill_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='进货明细';

SELECT '阶段3续表结构完成' AS result;
