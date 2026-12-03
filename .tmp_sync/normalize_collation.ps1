$ErrorActionPreference = 'Continue'
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$tables = @('mk_bill_reverse','mk_customer_category','mk_customer_price','mk_customer_price_log','mk_price_role_auth',
 'mk_sale_exchange','mk_sale_exchange_approve_log','mk_sale_exchange_item','mk_sale_return','mk_sale_return_item',
 'mk_supplier_ap','pms_payment_plan','pms_payment_record','sys_approval_switch',
 'mk_bid_archive','mk_bid_item','mk_customer_change_log','mk_dealer_profile','mk_dealer_sell_flow','mk_rebate_offset')
$dbs = @('ruoyi_cfsp','ruoyi_yddf','ruoyi_lyjs','ruoyi_yhny','ruoyi_ylsp','ry-vue')
foreach ($db in $dbs) {
  $existing = & $mysql -u root -pZBrj@2026 -N -e "SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA='$db';" 2>$null
  $set = @{}; foreach ($e in $existing) { $set[$e.Trim()] = $true }
  $sql = ''
  foreach ($t in $tables) { if ($set.ContainsKey($t)) { $sql += "ALTER TABLE $t CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;`n" } }
  if ($sql -ne '') {
    $f = "d:\EDOP_QY\EDOP_DWX\.tmp_sync\collate_$db.sql"
    [System.IO.File]::WriteAllText($f, $sql, (New-Object System.Text.UTF8Encoding($false)))
    cmd /c "`"$mysql`" -u root -pZBrj@2026 --default-character-set=utf8mb4 $db < `"$f`" 2>&1" | Where-Object { $_ -match 'ERROR' } | ForEach-Object { $_ }
    Write-Host "$db collation normalized"
  }
}
Write-Host 'DONE'
