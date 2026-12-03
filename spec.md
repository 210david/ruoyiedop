# DWX 生产打包方案（2026-12-01）

## 1. 目标

将 `d:\EDOP_QY\EDOP_DWX` 最新前后端重新打包到生产目录 `D:\EDOP\DWX`，并把 11-25 以来的增量数据库变更合并为**唯一一份幂等升级 SQL**，生产升级只需执行 1 个 .bat。

## 2. 产物清单（生产目录）

| 产物     | 路径                                             | 说明                                                        |
| ------ | ---------------------------------------------- | --------------------------------------------------------- |
| 后端 jar | `D:\EDOP\DWX\backend\edop-dwx-v10.jar`         | 沿用 v10 文件名（start.bat/stop.bat 已引用），旧包备份为 `*.old_20261201` |
| 前端     | `D:\EDOP\DWX\frontend\dist`                    | 旧 dist 备份为 `dist_old_20261201`                            |
| 合并 SQL | `D:\EDOP\DWX\sql\upgrade_20261201_all.sql`     | 唯一入口，幂等，可重复执行                                             |
| 升级脚本   | `D:\EDOP\DWX\sql\run_upgrade_20261201_dwx.bat` | 备份→执行→自检，模板沿用 `run_upgrade_20261124_dwx.bat`              |
| 部署说明   | `D:\EDOP\DWX\部署说明.md`                          | 追加 2026-12-01 章节                                          |

## 3. SQL 合并规则

* 只收录 **11-25 及以后**的本期变更脚本，按时间顺序拼接为 1 个文件。
* 去除所有 `USE xxx;`（生产库名 `edop_dwx`，脚本里硬编码的 `RUOYI_DWX`/`ry-vue` 必须删掉），由 .bat 指定库名。
* 每段加 `-- ==== [NN] 文件名 ====` banner，便于日志定位。
* 全部语句必须幂等（`IF NOT EXISTS` / `NOT EXISTS` / 列存在性判断），第二遍执行零报错、零新增。
* 排除：`edop_full.sql`、`backup_before_*`、`import_actual_data_*`、测试数据、只读校验类、`mk_all.sql`（含 DROP 业务表）、`mk_customer_type_system.sql`（非幂等 ALTER）、`mk_p2_batch6.sql`、`mk_price_rebate_standard_sync.sql`（后者以手写返利补丁替代）。

### 3.1 收录脚本（45 个，按序）

```
[01] upgrade_20261125_dwx_phase1_category_price.sql
[02] upgrade_20261125_dwx_phase2_menus.sql
[03] upgrade_20261125_dwx_phase3_billing.sql
[04] upgrade_20261125_dwx_phase3_return_exchange_purchase.sql
[05] upgrade_20261125_dwx_phase4_supplier_ap.sql
[06] upgrade_20261126_dwx_gapfix.sql
[07] upgrade_20261126_goods_category_init.sql
[08] upgrade_20261126_customer_category_init.sql
[09] upgrade_20261126_hide_marketing_menus.sql
[10] upgrade_20261126_material_aux_unit_price.sql
[11] upgrade_20261126_dwx_onestep_bill.sql
[12] upgrade_20261126_dwx_price_merge_phase1_migrate.sql
[13] upgrade_20261126_dwx_price_merge_phase3_menu.sql
[14] upgrade_20261126_fix_material_unit_label.sql
[15] upgrade_20261126_hide_promotion_bid_menus.sql
[16] upgrade_20261126_rename_exchange_return_menus.sql
[17] upgrade_20261126_exchange_order_driven.sql
[18] upgrade_20261126_exchange_approval.sql
[19] upgrade_20261126_exchange_manual_posting.sql
[20] upgrade_20261126_partial_stock_status.sql
[21] upgrade_20261126_exchange_status_split.sql
[22] upgrade_20261126_wms_inventory_log_enhance.sql
[23] approval_switch_init.sql
[24] red_reverse_init.sql
[25] upgrade_20261127_order_status_dict_fix.sql
[26] upgrade_20261129_payment_collection.sql
[27] upgrade_20261129_exchange_diff_merge.sql
[28] pms_payment_20261129.sql
[29] pms_order_pay_settle_dict_swap_20261129.sql
[30] pms_approval_switch_20261129.sql
[31] upgrade_20261129_purchase_billing_merge.sql
[32] upgrade_20261129_invoice_remove_pay.sql
[33] pms_stocklink_20261129.sql
[34] pms_dict_unify_pay_settle_20261129.sql   (wms_supplier 列互换改为守卫式)
[35] upgrade_20261130_wms_change_type_void.sql
[36] upgrade_20261130_wms_location_mode.sql
[37] upgrade_20261130_wms_move_transfer.sql
[38] upgrade_20261130_stock_policy.sql
[39] upgrade_20261130_purchase_bill_flow.sql
[40] fix_20261130_wms_material_expiry_flag.sql
[41] mk_customer_ar_20261130.sql
[42] mk_menu_adjust_20261130.sql
[43] pms_menu_adjust_20261130.sql
[44] pms_receive_no_audit_20261130.sql
[45] pms_return_no_auto_outbound_20261130.sql
```

### 3.2 手写补齐补丁（追加为 \[90] 段）

生产基线（edop\_full.sql，11-14）与开发库 `RUOYI_DWX` 的差异，脚本未覆盖部分必须补丁：

1. 菜单 907161 不存在于基线 → 强建为「采购业务流水」（parent 4197, order 8, path `billFlow`, component `pms/billFlow/index`, perms `pms:billFlow:list`）；若已存在则 UPDATE 纠正（基线同名 907161 为「单据打印中心」）。
2. `upgrade_20261125_dwx_phase5_reverse.sql` 中 907161「单据打印中心」页面不存在 → 只保留 `mk_bill_reverse` 建表 + 907150 按钮权限。
3. 907150 父级纠正为 907160。
4. 9062200「招投标档案」parent\_id=905886、visible='0'。
5. 2100 更名「移库/调拨管理」（若脚本未覆盖）。
6. 营销管理(4000)子菜单最终次序：4001=1, 4002=2, 4004=3, 4003=4, 4090=5, 4487=6, 4552=7(visible=1), 9062210=8, 907310=9, 907160=10, 905886=11(visible=1)；4487 下：4100=1, 907132=2, 4158=3, 4488=4, 4110=5, 4157=6, 4205=10；4140 order=99。
7. 返利拆分：9062221→「返利政策」(path `policy`, component `mk/rebate/policy/index`)；新建 907151「返利结算」(parent 9062210, order 3, path `settle`, component `mk/rebate/settle/index`, perms `marketing:rebate:list`, icon `money`)；4212/4213/4214/9062227/9062228 父级→907151；按 9062221 的角色授权同步 907151。
8. `mk_payment_plan` 补列 `source_type/source_no/settle_direction` + 索引 `idx_mk_payment_plan_source`（替换非幂等的 `add_exchange_settlement_phase1.sql`）。
9. `mk_order_return_item.material_id`、`wms_inbound_order.red_flag/red_ref_no`、`wms_outbound_order_detail.material_code/material_name/spec_model/unit` 三个无脚本差异，补幂等 ALTER。
10. `pms_dict_unify_pay_settle_20261129.sql` 的 `wms_supplier` 两列互换加守卫：仅当列注释 `NOT LIKE '%wms_settlement_type%'` 时才互换，随后统一 MODIFY 注释。

### 3.3 自检段 \[99]

`SELECT ... CASE WHEN ... THEN 'PASS' ELSE 'FAIL' END` 形式，覆盖：新表存在性（pms\_payment\_plan、pms\_payment\_record、sys\_approval\_switch、mk\_price\_role\_auth、mk\_sale\_exchange\_approve\_log、mk\_bill\_reverse）、关键列存在性（3.2 中全部列）、关键菜单（907161/907150/907151/9062210/907100/907110/907130/907133）的父级与组件、字典项（支付/结算状态、变动类型、库位模式）。

## 4. 验证方案

1. 用 `dwx_verify`（已由 edop\_full.sql 恢复的基线库）连续执行合并 SQL **两遍**：
   * 第 1 遍 exit=0；第 2 遍 exit=0 且日志无 `ERROR`；
   * 自检段 FAIL 数为 0。
2. 与开发库 `RUOYI_DWX` 做 information\_schema 差异比对（重点表列集合 + 菜单关键字段），只允许备份表差异。
3. 后端：`E:\DevTools\maven\bin\mvn.cmd -B clean package -DskipTests`，日志 `build-backend-20261201.log`，确认 `ruoyi-admin/target/edop-admin-dwx.jar` 生成。
4. 前端：`ruoyi-ui` 下 `npm run build:prod`，确认 `dist/index.html` 与 assets 最新时间戳。
5. 当前 83/8083 开发服务在运行，打包不冲突；拷贝前不停服务（生产 jar 未运行）。

## 5. 风险与回滚

* jar 覆盖前备份 `edop-dwx-v10.jar.old_20261201`；前端 `dist` 备份为 `dist_old_20261201`；数据库由 .bat 自动 `mysqldump` 备份 `backup_before_20261201.sql`。
* SQL 幂等，失败可修复后重跑；.bat 全程 ASCII 提示，避免服务器代码页问题。
* 升级后必须重启后端（新表/列 + 菜单缓存）。
