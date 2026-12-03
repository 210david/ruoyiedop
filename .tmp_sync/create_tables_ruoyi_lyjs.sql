SET FOREIGN_KEY_CHECKS=0;
CREATE TABLE IF NOT EXISTS `mk_bill_reverse` (
  `reverse_id` bigint NOT NULL AUTO_INCREMENT COMMENT '冲红ID',
  `reverse_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '冲红单号（R-）',
  `biz_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '业务类型（sale_billing销货 sale_return退货 sale_exchange换货 purchase_billing进货）',
  `orig_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '原单号',
  `reverse_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '冲红金额（正数记录，业务上取负）',
  `reverse_reason` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '冲红原因（必填）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '状态（1已冲红）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '操作人',
  `create_time` datetime DEFAULT NULL COMMENT '冲红时间',
  PRIMARY KEY (`reverse_id`),
  UNIQUE KEY `uk_bill_reverse_no` (`reverse_no`),
  KEY `idx_reverse_orig` (`biz_type`,`orig_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='单据冲红记录（负数反向单）';

CREATE TABLE IF NOT EXISTS `mk_customer_category` (
  `category_id` bigint NOT NULL AUTO_INCREMENT COMMENT '客户分类ID',
  `parent_id` bigint DEFAULT '0' COMMENT '父分类ID（0=根）',
  `category_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '分类名称（如：曲靖市场/超市市场）',
  `order_num` int DEFAULT '0' COMMENT '显示顺序',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`category_id`),
  KEY `idx_cust_cat_parent` (`parent_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='客户分类树（区域市场分类）';

CREATE TABLE IF NOT EXISTS `mk_customer_price` (
  `price_id` bigint NOT NULL AUTO_INCREMENT COMMENT '价格ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID（mk_customer）',
  `material_id` bigint NOT NULL COMMENT '物料ID（wms_material，成品）',
  `default_price` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '默认单价',
  `effective_date` date DEFAULT NULL COMMENT '生效日期',
  `price_locked` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '价格锁定（0未锁 1锁定，锁定后改价不回写）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`price_id`),
  UNIQUE KEY `uk_customer_material` (`customer_id`,`material_id`),
  KEY `idx_price_customer` (`customer_id`),
  KEY `idx_price_material` (`material_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='客户商品价格表（客户×商品默认价）';

CREATE TABLE IF NOT EXISTS `mk_customer_price_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志ID',
  `price_id` bigint DEFAULT NULL COMMENT '价格ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `old_price` decimal(14,2) DEFAULT NULL COMMENT '变更前价格',
  `new_price` decimal(14,2) NOT NULL COMMENT '变更后价格',
  `change_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT 'manual' COMMENT '变更类型（manual手工维护 order_writeback单据回写）',
  `order_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '来源单据编号（回写时记录）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '操作人',
  `create_time` datetime DEFAULT NULL COMMENT '操作时间',
  PRIMARY KEY (`log_id`),
  KEY `idx_price_log_cust` (`customer_id`,`material_id`),
  KEY `idx_price_log_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='客户商品价格变更日志';

CREATE TABLE IF NOT EXISTS `mk_price_role_auth` (
  `auth_id` bigint NOT NULL AUTO_INCREMENT COMMENT '授权ID',
  `role_id` bigint NOT NULL COMMENT '角色ID（sys_role）',
  `category_id` bigint NOT NULL COMMENT '客户分类节点ID（mk_customer_category，含子节点生效）',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (`auth_id`),
  UNIQUE KEY `uk_role_category` (`role_id`,`category_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='价格权限授权（角色×客户分类节点）';

CREATE TABLE IF NOT EXISTS `mk_sale_exchange` (
  `exchange_id` bigint NOT NULL AUTO_INCREMENT COMMENT '换货单ID',
  `exchange_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '换货单号（XSH-）',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `order_id` bigint DEFAULT NULL COMMENT '关联订单ID',
  `order_no` varchar(32) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联原销售订单号',
  `out_warehouse_id` bigint NOT NULL COMMENT '换出仓库ID',
  `in_warehouse_id` bigint NOT NULL COMMENT '换入仓库ID',
  `out_amount` decimal(14,2) DEFAULT '0.00' COMMENT '换出金额合计',
  `in_amount` decimal(14,2) DEFAULT '0.00' COMMENT '换入金额合计',
  `diff_amount` decimal(14,2) DEFAULT '0.00' COMMENT '换货差额（换出-换入，正数应收/负数应付）',
  `refunded_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '已退差额',
  `summary` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '摘要',
  `approve_opinion` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批意见',
  `approve_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批人',
  `approve_time` datetime DEFAULT NULL COMMENT '审批时间',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '4' COMMENT '状态（4草稿 0待审批 1审批通过待换货 2已驳回 3已完成已换货）',
  `is_reversed` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否已冲红',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `stock_done` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否已过账出入库 0否 1是',
  `refund_date` date DEFAULT NULL COMMENT '最近退款日期',
  PRIMARY KEY (`exchange_id`),
  UNIQUE KEY `uk_sale_exchange_no` (`exchange_no`),
  KEY `idx_exchange_cust` (`customer_id`),
  KEY `idx_exchange_order` (`order_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售换货单（换出出库+换入入库）';

CREATE TABLE IF NOT EXISTS `mk_sale_exchange_approve_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `exchange_id` bigint NOT NULL COMMENT '换货单ID',
  `action_type` char(1) NOT NULL COMMENT '操作类型（1提交审批 2审批通过 3审批驳回）',
  `approve_opinion` varchar(500) DEFAULT NULL COMMENT '审批意见',
  `approve_by` varchar(64) DEFAULT NULL COMMENT '操作人',
  `approve_time` datetime DEFAULT NULL COMMENT '操作时间',
  PRIMARY KEY (`log_id`),
  KEY `idx_seal_exchange_id` (`exchange_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='销售换货审批记录';

CREATE TABLE IF NOT EXISTS `mk_sale_exchange_item` (
  `item_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `exchange_id` bigint NOT NULL COMMENT '换货单ID',
  `direction` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '方向（0换出 1换入）',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `quantity` int NOT NULL COMMENT '数量',
  `unit_price` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '单价',
  `subtotal` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '小计',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`item_id`),
  KEY `idx_sei_exchange` (`exchange_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售换货明细';

CREATE TABLE IF NOT EXISTS `mk_sale_return` (
  `return_id` bigint NOT NULL AUTO_INCREMENT COMMENT '退货单ID',
  `return_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '退货单号（XT-）',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `warehouse_id` bigint NOT NULL COMMENT '收货仓库ID（成品库）',
  `return_amount` decimal(14,2) DEFAULT '0.00' COMMENT '退货总金额',
  `return_reason` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '退货原因/摘要',
  `settle_status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '结算状态（0待结算 1已现结 2已冲抵往来）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '状态（1已完成，一步式）',
  `is_reversed` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否已冲红（0否 1是）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '制单人',
  `create_time` datetime DEFAULT NULL COMMENT '录单时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`return_id`),
  UNIQUE KEY `uk_sale_return_no` (`return_no`),
  KEY `idx_sale_return_cust` (`customer_id`),
  KEY `idx_sale_return_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售退货单（一步式入库）';

CREATE TABLE IF NOT EXISTS `mk_sale_return_item` (
  `item_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `return_id` bigint NOT NULL COMMENT '退货单ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `quantity` int NOT NULL COMMENT '退货数量',
  `unit_price` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '退货单价',
  `subtotal` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '小计',
  `is_fee` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '费用行（0商品行 1费用行如运费，不参与库存）',
  `fee_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '费用名称（费用行使用，如：运费）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`item_id`),
  KEY `idx_sri_return` (`return_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售退货明细';

CREATE TABLE IF NOT EXISTS `mk_supplier_ap` (
  `ap_id` bigint NOT NULL AUTO_INCREMENT COMMENT '应付记录ID',
  `supplier_id` bigint NOT NULL COMMENT '供应商ID（wms_supplier）',
  `ref_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '单据类型（purchase进货 return退货退款 payment付款核销）',
  `ref_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '关联单据号',
  `amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '发生金额（进货正/退货退款与付款负）',
  `paid_amount` decimal(14,2) DEFAULT '0.00' COMMENT '已核销金额（仅purchase行维护）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `create_time` datetime DEFAULT NULL,
  PRIMARY KEY (`ap_id`),
  KEY `idx_ap_supplier` (`supplier_id`),
  KEY `idx_ap_ref` (`ref_type`,`ref_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='供应商应付流水（进货+，退货/付款-）';

CREATE TABLE IF NOT EXISTS `pms_payment_plan` (
  `plan_id` bigint NOT NULL AUTO_INCREMENT COMMENT '应付ID',
  `contract_id` bigint DEFAULT NULL COMMENT '合同ID',
  `contract_no` varchar(64) DEFAULT NULL COMMENT '合同编号',
  `order_id` bigint DEFAULT NULL COMMENT '采购订单ID',
  `order_no` varchar(64) DEFAULT NULL COMMENT '采购订单编号',
  `supplier_id` bigint NOT NULL COMMENT '供应商ID',
  `period_no` int NOT NULL DEFAULT '1' COMMENT '期次',
  `plan_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '应付金额',
  `return_amount` decimal(18,2) DEFAULT '0.00' COMMENT '退货冲减金额（有效退货单汇总）',
  `plan_date` date DEFAULT NULL COMMENT '应付日期',
  `actual_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '已付金额',
  `actual_date` date DEFAULT NULL COMMENT '最近付款日期',
  `product_detail` varchar(1000) DEFAULT NULL COMMENT '商品明细',
  `payment_status` char(1) NOT NULL DEFAULT '0' COMMENT '付款状态(0待付款 1已付款 2已逾期 3部分付款)',
  `payment_method` varchar(10) DEFAULT NULL COMMENT '付款方式(0银行转账 1承兑汇票 2现金 3其他)',
  `bank_account` varchar(100) DEFAULT NULL COMMENT '银行账户',
  `pay_attachment` varchar(500) DEFAULT NULL COMMENT '付款凭证附件',
  `overdue_flag` char(1) NOT NULL DEFAULT '0' COMMENT '是否逾期(0否 1是)',
  `source_type` varchar(20) NOT NULL DEFAULT 'order' COMMENT '来源类型(order=采购订单)',
  `source_no` varchar(64) DEFAULT NULL COMMENT '来源单据编号',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`plan_id`),
  KEY `idx_pp_order` (`order_id`),
  KEY `idx_pp_supplier` (`supplier_id`),
  KEY `idx_pp_status` (`payment_status`),
  KEY `idx_pp_date` (`plan_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='采购应付信息表';

CREATE TABLE IF NOT EXISTS `pms_payment_record` (
  `record_id` bigint NOT NULL AUTO_INCREMENT COMMENT '付款记录ID',
  `plan_id` bigint NOT NULL COMMENT '应付ID',
  `order_id` bigint DEFAULT NULL COMMENT '采购订单ID',
  `order_no` varchar(64) DEFAULT NULL COMMENT '采购订单编号',
  `supplier_id` bigint DEFAULT NULL COMMENT '供应商ID',
  `this_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '本次付款金额',
  `payment_method` varchar(10) DEFAULT NULL COMMENT '付款方式(0银行转账 1承兑汇票 2现金 3其他)',
  `bank_account` varchar(100) DEFAULT NULL COMMENT '银行账户',
  `pay_attachment` varchar(500) DEFAULT NULL COMMENT '付款凭证附件',
  `payment_date` date NOT NULL COMMENT '付款日期',
  `confirm_status` char(1) NOT NULL DEFAULT '0' COMMENT '确认状态(0待确认 1已确认 2已驳回)',
  `confirm_by` varchar(64) DEFAULT NULL COMMENT '确认人',
  `confirm_time` datetime DEFAULT NULL COMMENT '确认时间',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`record_id`),
  KEY `idx_pr_plan` (`plan_id`),
  KEY `idx_pr_supplier` (`supplier_id`),
  KEY `idx_pr_confirm` (`confirm_status`),
  KEY `idx_pr_date` (`payment_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='采购实际付款登记表';

CREATE TABLE IF NOT EXISTS `sys_approval_switch` (
  `switch_id` bigint NOT NULL AUTO_INCREMENT COMMENT '开关ID',
  `switch_key` varchar(64) COLLATE utf8mb4_general_ci NOT NULL COMMENT '开关编码（业务代码引用，不可变更）',
  `switch_name` varchar(64) COLLATE utf8mb4_general_ci NOT NULL COMMENT '开关名称',
  `switch_group` varchar(32) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '业务分组（销售管理/合同管理/线索管理/返利管理/内容营销）',
  `audit_enabled` char(1) COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '审批开关（1启用审批 0关闭审批自动通过）',
  `effect_desc` varchar(200) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '关闭审批后的效果说明',
  `order_num` int DEFAULT '0' COMMENT '显示顺序',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '备注',
  PRIMARY KEY (`switch_id`),
  UNIQUE KEY `uk_switch_key` (`switch_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='业务审批开关表';

CREATE TABLE IF NOT EXISTS `mk_bid_archive` (
  `bid_id` bigint NOT NULL AUTO_INCREMENT COMMENT '投标ID',
  `bid_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '投标编号',
  `bid_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '投标项目名称',
  `tender_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '招标编号',
  `tender_org` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '招标机构',
  `customer_id` bigint DEFAULT NULL COMMENT '客户ID',
  `customer_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '客户名称',
  `bid_date` date DEFAULT NULL COMMENT '投标日期',
  `open_date` date DEFAULT NULL COMMENT '开标日期',
  `bid_amount` decimal(14,2) DEFAULT '0.00' COMMENT '投标金额',
  `deposit` decimal(14,2) DEFAULT '0.00' COMMENT '保证金',
  `bid_status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0编制 1已投标 2中标 3未中标 4废标）',
  `win_amount` decimal(14,2) DEFAULT NULL COMMENT '中标金额',
  `contract_id` bigint DEFAULT NULL COMMENT '关联合同ID',
  `contract_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联合同编号',
  `result_date` date DEFAULT NULL COMMENT '结果日期',
  `attachment` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '投标附件',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`bid_id`),
  UNIQUE KEY `uk_bid_no` (`bid_no`),
  KEY `idx_bid_customer` (`customer_id`),
  KEY `idx_bid_status` (`bid_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='招投标档案';

CREATE TABLE IF NOT EXISTS `mk_bid_item` (
  `item_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `bid_id` bigint NOT NULL COMMENT '投标ID',
  `line_no` int DEFAULT '0' COMMENT '行号',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID',
  `material_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码',
  `product_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '品名',
  `product_spec` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单位',
  `quantity` int DEFAULT '1' COMMENT '数量',
  `unit_price` decimal(14,2) DEFAULT '0.00' COMMENT '单价',
  `subtotal` decimal(14,2) DEFAULT '0.00' COMMENT '小计',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`item_id`),
  KEY `idx_bid_item_bid` (`bid_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='投标明细';

CREATE TABLE IF NOT EXISTS `mk_customer_change_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `change_type` varchar(20) NOT NULL COMMENT '变更类型（customer_type客户类型 parent上级经销商）',
  `old_value` varchar(200) DEFAULT NULL COMMENT '变更前值',
  `new_value` varchar(200) DEFAULT NULL COMMENT '变更后值',
  `change_reason` varchar(500) DEFAULT NULL COMMENT '变更原因',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`log_id`),
  KEY `idx_change_customer` (`customer_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='客户变更日志';

CREATE TABLE IF NOT EXISTS `mk_dealer_profile` (
  `profile_id` bigint NOT NULL AUTO_INCREMENT COMMENT '档案ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `dealer_level` char(1) DEFAULT NULL COMMENT '经销层级（1一级 2二级）',
  `auth_regions` varchar(500) DEFAULT NULL COMMENT '授权区域（省市区JSON）',
  `auth_categories` varchar(500) DEFAULT NULL COMMENT '授权品类（物料分类ID串）',
  `deposit_amount` decimal(14,2) DEFAULT '0.00' COMMENT '保证金（仅档案金额，收退台账独立立项）',
  `coop_start_date` date DEFAULT NULL COMMENT '合作开始日期',
  `coop_end_date` date DEFAULT NULL COMMENT '合作结束日期',
  `status` char(1) DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`profile_id`),
  UNIQUE KEY `uk_customer` (`customer_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='经销商扩展档案';

CREATE TABLE IF NOT EXISTS `mk_dealer_sell_flow` (
  `flow_id` bigint NOT NULL AUTO_INCREMENT COMMENT '流向ID',
  `dealer_id` bigint NOT NULL COMMENT '经销商客户ID',
  `flow_date` date NOT NULL COMMENT '流向日期',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `batch_no` varchar(64) DEFAULT NULL COMMENT '批次号（启用批次管理的行业/物料必填，其他可空）',
  `quantity` decimal(18,4) NOT NULL COMMENT '数量',
  `downstream_type` char(1) DEFAULT NULL COMMENT '下游客户类型（1企业 2经销商 3个人 4终端不详）',
  `downstream_name` varchar(200) DEFAULT NULL COMMENT '下游客户名称',
  `shipment_id` bigint DEFAULT NULL COMMENT '来源发货单ID',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`flow_id`),
  UNIQUE KEY `uk_shipment_material` (`shipment_id`,`material_id`),
  KEY `idx_flow_batch` (`batch_no`),
  KEY `idx_dealer_date` (`dealer_id`,`flow_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='经销商分销流向登记';

CREATE TABLE IF NOT EXISTS `mk_rebate_offset` (
  `offset_id` bigint NOT NULL AUTO_INCREMENT COMMENT '冲抵ID',
  `settle_id` bigint NOT NULL COMMENT '返利结算单ID',
  `offset_amount` decimal(14,2) NOT NULL COMMENT '本次冲抵金额',
  `offset_date` date NOT NULL COMMENT '冲抵日期',
  `audit_status` char(1) DEFAULT '0' COMMENT '审批状态（0待财务审核 1审核通过 2驳回）——一级审批，财务审核通过即生效',
  `audit_by` varchar(64) DEFAULT NULL COMMENT '审核人',
  `audit_time` datetime DEFAULT NULL COMMENT '审核时间',
  `audit_opinion` varchar(500) DEFAULT NULL COMMENT '审核意见',
  `msg_id` bigint DEFAULT NULL COMMENT '财务待办消息ID（消息中心推送，红票开票依据）',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`offset_id`),
  KEY `idx_offset_settle` (`settle_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='返利冲抵台账';

SET FOREIGN_KEY_CHECKS=1;
