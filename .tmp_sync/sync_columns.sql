-- 跨仓同步：仓库/营销/采购模块新增字段（幂等）
-- 由 dwx 同步生成，可重复执行

-- 1. wms_warehouse.enable_location
SET @cx1 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_warehouse' AND COLUMN_NAME='enable_location');
SET @dx1 = IF(@cx1 = 0, 'ALTER TABLE `wms_warehouse` ADD COLUMN `enable_location` TINYINT(1) NOT NULL DEFAULT 0 COMMENT ''是否启用库位管理：0仓库级 1库位级''', 'SELECT 1');
PREPARE sx1 FROM @dx1; EXECUTE sx1; DEALLOCATE PREPARE sx1;

-- 2. wms_warehouse.allow_negative
SET @cx2 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_warehouse' AND COLUMN_NAME='allow_negative');
SET @dx2 = IF(@cx2 = 0, 'ALTER TABLE `wms_warehouse` ADD COLUMN `allow_negative` CHAR(1) NULL DEFAULT NULL COMMENT ''负库存策略：1允许 0不允许 空跟随全局''', 'SELECT 1');
PREPARE sx2 FROM @dx2; EXECUTE sx2; DEALLOCATE PREPARE sx2;

-- 3. wms_move_order.from_warehouse_id
SET @cx3 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_move_order' AND COLUMN_NAME='from_warehouse_id');
SET @dx3 = IF(@cx3 = 0, 'ALTER TABLE `wms_move_order` ADD COLUMN `from_warehouse_id` BIGINT NULL COMMENT ''源仓库ID''', 'SELECT 1');
PREPARE sx3 FROM @dx3; EXECUTE sx3; DEALLOCATE PREPARE sx3;

-- 4. wms_move_order.to_warehouse_id
SET @cx4 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_move_order' AND COLUMN_NAME='to_warehouse_id');
SET @dx4 = IF(@cx4 = 0, 'ALTER TABLE `wms_move_order` ADD COLUMN `to_warehouse_id` BIGINT NULL COMMENT ''目标仓库ID''', 'SELECT 1');
PREPARE sx4 FROM @dx4; EXECUTE sx4; DEALLOCATE PREPARE sx4;

-- 5. wms_outbound_order.red_flag
SET @cx5 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_outbound_order' AND COLUMN_NAME='red_flag');
SET @dx5 = IF(@cx5 = 0, 'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_flag` CHAR(1) NULL DEFAULT ''0'' COMMENT ''冲红标识（0正常 1红字反冲）''', 'SELECT 1');
PREPARE sx5 FROM @dx5; EXECUTE sx5; DEALLOCATE PREPARE sx5;

-- 6. wms_outbound_order.red_ref_no
SET @cx6 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_outbound_order' AND COLUMN_NAME='red_ref_no');
SET @dx6 = IF(@cx6 = 0, 'ALTER TABLE `wms_outbound_order` ADD COLUMN `red_ref_no` VARCHAR(50) NULL COMMENT ''红冲关联单号''', 'SELECT 1');
PREPARE sx6 FROM @dx6; EXECUTE sx6; DEALLOCATE PREPARE sx6;

-- 7. wms_inbound_order.red_flag
SET @cx7 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_inbound_order' AND COLUMN_NAME='red_flag');
SET @dx7 = IF(@cx7 = 0, 'ALTER TABLE `wms_inbound_order` ADD COLUMN `red_flag` CHAR(1) NULL DEFAULT ''0'' COMMENT ''冲红标识（0正常 1红字反冲）''', 'SELECT 1');
PREPARE sx7 FROM @dx7; EXECUTE sx7; DEALLOCATE PREPARE sx7;

-- 8. wms_inbound_order.red_ref_no
SET @cx8 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_inbound_order' AND COLUMN_NAME='red_ref_no');
SET @dx8 = IF(@cx8 = 0, 'ALTER TABLE `wms_inbound_order` ADD COLUMN `red_ref_no` VARCHAR(50) NULL COMMENT ''红冲关联单号''', 'SELECT 1');
PREPARE sx8 FROM @dx8; EXECUTE sx8; DEALLOCATE PREPARE sx8;

-- 9. wms_outbound_order_detail.material_code
SET @cx9 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_outbound_order_detail' AND COLUMN_NAME='material_code');
SET @dx9 = IF(@cx9 = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `material_code` VARCHAR(64) NULL COMMENT ''商品编码冗余''', 'SELECT 1');
PREPARE sx9 FROM @dx9; EXECUTE sx9; DEALLOCATE PREPARE sx9;

-- 10. wms_outbound_order_detail.material_name
SET @cx10 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_outbound_order_detail' AND COLUMN_NAME='material_name');
SET @dx10 = IF(@cx10 = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `material_name` VARCHAR(128) NULL COMMENT ''商品名称冗余''', 'SELECT 1');
PREPARE sx10 FROM @dx10; EXECUTE sx10; DEALLOCATE PREPARE sx10;

-- 11. wms_outbound_order_detail.spec_model
SET @cx11 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_outbound_order_detail' AND COLUMN_NAME='spec_model');
SET @dx11 = IF(@cx11 = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `spec_model` VARCHAR(128) NULL COMMENT ''规格型号冗余''', 'SELECT 1');
PREPARE sx11 FROM @dx11; EXECUTE sx11; DEALLOCATE PREPARE sx11;

-- 12. wms_outbound_order_detail.unit
SET @cx12 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_outbound_order_detail' AND COLUMN_NAME='unit');
SET @dx12 = IF(@cx12 = 0, 'ALTER TABLE `wms_outbound_order_detail` ADD COLUMN `unit` VARCHAR(32) NULL COMMENT ''计量单位冗余''', 'SELECT 1');
PREPARE sx12 FROM @dx12; EXECUTE sx12; DEALLOCATE PREPARE sx12;

-- 13. wms_material.aux_unit
SET @cx13 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_material' AND COLUMN_NAME='aux_unit');
SET @dx13 = IF(@cx13 = 0, 'ALTER TABLE `wms_material` ADD COLUMN `aux_unit` VARCHAR(20) NULL COMMENT ''辅助计量单位''', 'SELECT 1');
PREPARE sx13 FROM @dx13; EXECUTE sx13; DEALLOCATE PREPARE sx13;

-- 14. wms_material.aux_rate
SET @cx14 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_material' AND COLUMN_NAME='aux_rate');
SET @dx14 = IF(@cx14 = 0, 'ALTER TABLE `wms_material` ADD COLUMN `aux_rate` DECIMAL(18,4) NULL COMMENT ''辅助单位换算率''', 'SELECT 1');
PREPARE sx14 FROM @dx14; EXECUTE sx14; DEALLOCATE PREPARE sx14;

-- 15. wms_material.sale_price
SET @cx15 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_material' AND COLUMN_NAME='sale_price');
SET @dx15 = IF(@cx15 = 0, 'ALTER TABLE `wms_material` ADD COLUMN `sale_price` DECIMAL(18,2) NULL COMMENT ''商品默认售价''', 'SELECT 1');
PREPARE sx15 FROM @dx15; EXECUTE sx15; DEALLOCATE PREPARE sx15;

-- 16. wms_material.goods_category_id
SET @cx16 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='wms_material' AND COLUMN_NAME='goods_category_id');
SET @dx16 = IF(@cx16 = 0, 'ALTER TABLE `wms_material` ADD COLUMN `goods_category_id` BIGINT NULL COMMENT ''商品分类ID''', 'SELECT 1');
PREPARE sx16 FROM @dx16; EXECUTE sx16; DEALLOCATE PREPARE sx16;

-- 17. mk_payment_plan.source_type
SET @cx17 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_payment_plan' AND COLUMN_NAME='source_type');
SET @dx17 = IF(@cx17 = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `source_type` VARCHAR(20) NOT NULL DEFAULT ''order'' COMMENT ''来源类型：order订单 exchange换货''', 'SELECT 1');
PREPARE sx17 FROM @dx17; EXECUTE sx17; DEALLOCATE PREPARE sx17;

-- 18. mk_payment_plan.source_no
SET @cx18 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_payment_plan' AND COLUMN_NAME='source_no');
SET @dx18 = IF(@cx18 = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `source_no` VARCHAR(64) NULL COMMENT ''来源业务单号''', 'SELECT 1');
PREPARE sx18 FROM @dx18; EXECUTE sx18; DEALLOCATE PREPARE sx18;

-- 19. mk_payment_plan.receivable_amount
SET @cx19 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_payment_plan' AND COLUMN_NAME='receivable_amount');
SET @dx19 = IF(@cx19 = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `receivable_amount` DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''应收金额''', 'SELECT 1');
PREPARE sx19 FROM @dx19; EXECUTE sx19; DEALLOCATE PREPARE sx19;

-- 20. mk_payment_plan.return_amount
SET @cx20 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_payment_plan' AND COLUMN_NAME='return_amount');
SET @dx20 = IF(@cx20 = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `return_amount` DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''退货金额''', 'SELECT 1');
PREPARE sx20 FROM @dx20; EXECUTE sx20; DEALLOCATE PREPARE sx20;

-- 21. mk_payment_plan.exchange_diff_amount
SET @cx21 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_payment_plan' AND COLUMN_NAME='exchange_diff_amount');
SET @dx21 = IF(@cx21 = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `exchange_diff_amount` DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT ''换货差额''', 'SELECT 1');
PREPARE sx21 FROM @dx21; EXECUTE sx21; DEALLOCATE PREPARE sx21;

-- 22. mk_payment_plan.settle_direction
SET @cx22 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_payment_plan' AND COLUMN_NAME='settle_direction');
SET @dx22 = IF(@cx22 = 0, 'ALTER TABLE `mk_payment_plan` ADD COLUMN `settle_direction` CHAR(1) NOT NULL DEFAULT ''1'' COMMENT ''结算方向：1收款 2退款''', 'SELECT 1');
PREPARE sx22 FROM @dx22; EXECUTE sx22; DEALLOCATE PREPARE sx22;

-- 23. mk_customer.category_id
SET @cx23 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_customer' AND COLUMN_NAME='category_id');
SET @dx23 = IF(@cx23 = 0, 'ALTER TABLE `mk_customer` ADD COLUMN `category_id` BIGINT NULL COMMENT ''客户分类ID''', 'SELECT 1');
PREPARE sx23 FROM @dx23; EXECUTE sx23; DEALLOCATE PREPARE sx23;

-- 24. mk_order_return_item.material_id
SET @cx24 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_order_return_item' AND COLUMN_NAME='material_id');
SET @dx24 = IF(@cx24 = 0, 'ALTER TABLE `mk_order_return_item` ADD COLUMN `material_id` BIGINT NULL COMMENT ''物料ID''', 'SELECT 1');
PREPARE sx24 FROM @dx24; EXECUTE sx24; DEALLOCATE PREPARE sx24;

-- 25. mk_order_return_item.stock_in_qty
SET @cx25 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_order_return_item' AND COLUMN_NAME='stock_in_qty');
SET @dx25 = IF(@cx25 = 0, 'ALTER TABLE `mk_order_return_item` ADD COLUMN `stock_in_qty` DECIMAL(14,2) NULL DEFAULT 0.00 COMMENT ''已入库数量''', 'SELECT 1');
PREPARE sx25 FROM @dx25; EXECUTE sx25; DEALLOCATE PREPARE sx25;

-- 26. mk_price_policy.price_locked
SET @cx26 = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='mk_price_policy' AND COLUMN_NAME='price_locked');
SET @dx26 = IF(@cx26 = 0, 'ALTER TABLE `mk_price_policy` ADD COLUMN `price_locked` CHAR(1) NULL DEFAULT ''0'' COMMENT ''价格锁定''', 'SELECT 1');
PREPARE sx26 FROM @dx26; EXECUTE sx26; DEALLOCATE PREPARE sx26;

-- 商品分类表（成品分类，material 页面 JOIN 依赖）
CREATE TABLE IF NOT EXISTS `wms_goods_category` (
  `category_id` bigint NOT NULL AUTO_INCREMENT COMMENT '商品分类ID',
  `parent_id` bigint DEFAULT '0' COMMENT '父分类ID（0=根）',
  `category_name` varchar(100) NOT NULL COMMENT '分类名称',
  `order_num` int DEFAULT '0' COMMENT '显示顺序',
  `status` char(1) DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`category_id`),
  KEY `idx_goods_cat_parent` (`parent_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='商品分类树（销售视角，成品分类）';

