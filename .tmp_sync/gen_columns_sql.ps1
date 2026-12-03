$ErrorActionPreference = 'Stop'
$out = 'd:\EDOP_QY\EDOP_DWX\.tmp_sync\sync_columns.sql'
$cols = @(
  @('wms_warehouse','enable_location','TINYINT(1) NOT NULL DEFAULT 0',"是否启用库位管理：0仓库级 1库位级"),
  @('wms_warehouse','allow_negative','CHAR(1) NULL DEFAULT NULL',"负库存策略：1允许 0不允许 空跟随全局"),
  @('wms_move_order','from_warehouse_id','BIGINT NULL',"源仓库ID"),
  @('wms_move_order','to_warehouse_id','BIGINT NULL',"目标仓库ID"),
  @('wms_outbound_order','red_flag','CHAR(1) NULL DEFAULT ''0''',"冲红标识（0正常 1红字反冲）"),
  @('wms_outbound_order','red_ref_no','VARCHAR(50) NULL',"红冲关联单号"),
  @('wms_inbound_order','red_flag','CHAR(1) NULL DEFAULT ''0''',"冲红标识（0正常 1红字反冲）"),
  @('wms_inbound_order','red_ref_no','VARCHAR(50) NULL',"红冲关联单号"),
  @('wms_outbound_order_detail','material_code','VARCHAR(64) NULL',"商品编码冗余"),
  @('wms_outbound_order_detail','material_name','VARCHAR(128) NULL',"商品名称冗余"),
  @('wms_outbound_order_detail','spec_model','VARCHAR(128) NULL',"规格型号冗余"),
  @('wms_outbound_order_detail','unit','VARCHAR(32) NULL',"计量单位冗余"),
  @('wms_material','aux_unit','VARCHAR(20) NULL',"辅助计量单位"),
  @('wms_material','aux_rate','DECIMAL(18,4) NULL',"辅助单位换算率"),
  @('wms_material','sale_price','DECIMAL(18,2) NULL',"商品默认售价"),
  @('wms_material','goods_category_id','BIGINT NULL',"商品分类ID"),
  @('mk_payment_plan','source_type','VARCHAR(20) NOT NULL DEFAULT ''order''',"来源类型：order订单 exchange换货"),
  @('mk_payment_plan','source_no','VARCHAR(64) NULL',"来源业务单号"),
  @('mk_payment_plan','receivable_amount','DECIMAL(14,2) NOT NULL DEFAULT 0.00',"应收金额"),
  @('mk_payment_plan','return_amount','DECIMAL(14,2) NOT NULL DEFAULT 0.00',"退货金额"),
  @('mk_payment_plan','exchange_diff_amount','DECIMAL(14,2) NOT NULL DEFAULT 0.00',"换货差额"),
  @('mk_payment_plan','settle_direction','CHAR(1) NOT NULL DEFAULT ''1''',"结算方向：1收款 2退款"),
  @('mk_customer','category_id','BIGINT NULL',"客户分类ID"),
  @('mk_order_return_item','material_id','BIGINT NULL',"物料ID"),
  @('mk_order_return_item','stock_in_qty','DECIMAL(14,2) NULL DEFAULT 0.00',"已入库数量"),
  @('mk_price_policy','price_locked','CHAR(1) NULL DEFAULT ''0''',"价格锁定")
)
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine("-- 跨仓同步：仓库/营销/采购模块新增字段（幂等）")
[void]$sb.AppendLine("-- 由 dwx 同步生成，可重复执行")
[void]$sb.AppendLine("")
$i = 0
foreach ($c in $cols) {
  $i++
  $t = $c[0]; $col = $c[1]; $def = $c[2]; $cmt = $c[3]
  $defEsc = $def -replace "'", "''"
  $cmtEsc = $cmt -replace "'", "''"
  [void]$sb.AppendLine("-- $i. $t.$col")
  [void]$sb.AppendLine("SET @cx$i = (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='$t' AND COLUMN_NAME='$col');")
  [void]$sb.AppendLine("SET @dx$i = IF(@cx$i = 0, 'ALTER TABLE ``$t`` ADD COLUMN ``$col`` $defEsc COMMENT ''$cmtEsc''', 'SELECT 1');")
  [void]$sb.AppendLine("PREPARE sx$i FROM @dx$i; EXECUTE sx$i; DEALLOCATE PREPARE sx$i;")
  [void]$sb.AppendLine("")
}
[void]$sb.AppendLine("-- 商品分类表（成品分类，material 页面 JOIN 依赖）")
[void]$sb.AppendLine("CREATE TABLE IF NOT EXISTS ``wms_goods_category`` (")
[void]$sb.AppendLine("  ``category_id`` bigint NOT NULL AUTO_INCREMENT COMMENT '商品分类ID',")
[void]$sb.AppendLine("  ``parent_id`` bigint DEFAULT '0' COMMENT '父分类ID（0=根）',")
[void]$sb.AppendLine("  ``category_name`` varchar(100) NOT NULL COMMENT '分类名称',")
[void]$sb.AppendLine("  ``order_num`` int DEFAULT '0' COMMENT '显示顺序',")
[void]$sb.AppendLine("  ``status`` char(1) DEFAULT '0' COMMENT '状态（0正常 1停用）',")
[void]$sb.AppendLine("  ``del_flag`` char(1) DEFAULT '0' COMMENT '删除标志（0存在 2删除）',")
[void]$sb.AppendLine("  ``create_by`` varchar(64) DEFAULT '' COMMENT '创建者',")
[void]$sb.AppendLine("  ``create_time`` datetime DEFAULT NULL COMMENT '创建时间',")
[void]$sb.AppendLine("  ``update_by`` varchar(64) DEFAULT '' COMMENT '更新者',")
[void]$sb.AppendLine("  ``update_time`` datetime DEFAULT NULL COMMENT '更新时间',")
[void]$sb.AppendLine("  ``remark`` varchar(500) DEFAULT NULL COMMENT '备注',")
[void]$sb.AppendLine("  PRIMARY KEY (``category_id``),")
[void]$sb.AppendLine("  KEY ``idx_goods_cat_parent`` (``parent_id``)")
[void]$sb.AppendLine(") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='商品分类树（销售视角，成品分类）';")
[void]$sb.AppendLine("")
[System.IO.File]::WriteAllText($out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "generated: $out"
