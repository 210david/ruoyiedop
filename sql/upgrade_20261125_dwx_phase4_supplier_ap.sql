-- ============================================================
-- 滇味鲜系统改造 - 阶段4：供应商应付台账与付款管理
--   mk_supplier_ap 供应商应付流水（进货+退款-付款核销）
--   mk_supplier_payment 供应商付款单（支持一单核销多笔进货）
-- 幂等。
-- ============================================================

-- 供应商应付流水（按进货单逐笔记应付，付款核销逐笔记录）
CREATE TABLE IF NOT EXISTS mk_supplier_ap (
    ap_id          BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '应付记录ID',
    supplier_id    BIGINT         NOT NULL                 COMMENT '供应商ID（wms_supplier）',
    ref_type       VARCHAR(20)    NOT NULL                 COMMENT '单据类型（purchase进货 return退货退款 payment付款核销）',
    ref_no         VARCHAR(32)    NOT NULL                 COMMENT '关联单据号',
    amount         DECIMAL(14,2)  NOT NULL DEFAULT 0       COMMENT '发生金额（进货正/退货退款与付款负）',
    paid_amount    DECIMAL(14,2)  DEFAULT 0                COMMENT '已核销金额（仅purchase行维护）',
    remark         VARCHAR(500),
    create_by      VARCHAR(64)    DEFAULT '',
    create_time    DATETIME,
    PRIMARY KEY (ap_id),
    KEY idx_ap_supplier (supplier_id),
    KEY idx_ap_ref (ref_type, ref_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='供应商应付流水（进货+，退货/付款-）';

-- 供应商付款单
CREATE TABLE IF NOT EXISTS mk_supplier_payment (
    payment_id     BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '付款ID',
    payment_no     VARCHAR(32)    NOT NULL                 COMMENT '付款单号',
    supplier_id    BIGINT         NOT NULL                 COMMENT '供应商ID',
    pay_amount     DECIMAL(14,2)  NOT NULL                 COMMENT '本次付款金额',
    pay_account    VARCHAR(100)                            COMMENT '付款账户',
    status         CHAR(1)        DEFAULT '1'              COMMENT '状态（1已完成）',
    is_reversed    CHAR(1)        DEFAULT '0'              COMMENT '是否已冲红',
    remark         VARCHAR(500),
    create_by      VARCHAR(64)    DEFAULT '',
    create_time    DATETIME,
    PRIMARY KEY (payment_id),
    UNIQUE KEY uk_supplier_pay_no (payment_no),
    KEY idx_payment_supplier (supplier_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='供应商付款单';

-- 付款核销明细（一笔款核销多张进货单）
CREATE TABLE IF NOT EXISTS mk_supplier_payment_item (
    item_id        BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '核销明细ID',
    payment_id     BIGINT         NOT NULL                 COMMENT '付款ID',
    ap_id          BIGINT         NOT NULL                 COMMENT '应付记录ID（进货行）',
    write_off_amt  DECIMAL(14,2)  NOT NULL                 COMMENT '本次核销金额',
    PRIMARY KEY (item_id),
    KEY idx_spi_payment (payment_id),
    KEY idx_spi_ap (ap_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='付款核销明细';

-- 进货单生成应付：由应用层在开单时插入 mk_supplier_ap(ref_type=purchase)，无需触发器。

SELECT '阶段4应付表结构完成' AS result;

-- 付款单编号规则
INSERT INTO `mk_number_rule` (`rule_code`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'pms_payment', '供应商付款单号', 'FK', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', '0', 'admin', sysdate(), '供应商付款登记单号'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='pms_payment');

-- 应付台账菜单（采购管理 > 采购订单执行，排在发票结算之前）
SET @pmsRecvDirId = (SELECT menu_id FROM sys_menu WHERE parent_id = 4197 AND path = 'receive' AND menu_type = 'M' LIMIT 1);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907140, '供应商应付', @pmsRecvDirId, 3, 'supplierAp', 'mk/supplierAp/index', '', 'MkSupplierAp', 1, 0, 'C', '0', '0', 'mk:supplierAp:list', 'money', 'admin', sysdate(), '供应商应付台账与付款管理（实时查询余额/明细/流水）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907140);

-- 幂等纠正：历史版本曾挂在营销管理>价格与返利下，统一归位到采购订单执行目录，并让发票结算排在其后
UPDATE sys_menu SET parent_id = @pmsRecvDirId, order_num = 3
WHERE menu_id = 907140 AND @pmsRecvDirId IS NOT NULL;
UPDATE sys_menu SET order_num = 4
WHERE parent_id = @pmsRecvDirId AND menu_name = '发票结算';
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907141, '付款登记', 907140, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:supplierAp:pay', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907141);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (907140,907141)
AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);
