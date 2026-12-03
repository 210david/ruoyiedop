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
  $sb = New-Object System.Text.StringBuilder
  [void]$sb.AppendLine('SET FOREIGN_KEY_CHECKS=0;')
  $made = 0
  foreach ($t in $tables) {
    if ($set.ContainsKey($t)) { continue }
    $out = & $mysql -u root -pZBrj@2026 -N -e "SHOW CREATE TABLE $t;" ruoyi_dwx 2>$null
    $raw = ($out -join "`n")
    $idx = $raw.IndexOf('CREATE TABLE')
    $ddl = ''
    if ($idx -ge 0) { $ddl = $raw.Substring($idx) }
    $ddl = $ddl -replace '\\n', "`n"
    $ddl = $ddl -replace '\\t', "`t"
    $ddl = $ddl -replace '\\r', ''
    if ([string]::IsNullOrWhiteSpace($ddl)) { Write-Host "  [WARN] no ddl for $t"; continue }
    $ddl = $ddl -replace ' AUTO_INCREMENT=\d+', ''
    $ddl = $ddl -replace '^CREATE TABLE', 'CREATE TABLE IF NOT EXISTS'
    [void]$sb.AppendLine($ddl + ';')
    [void]$sb.AppendLine('')
    $made++
  }
  [void]$sb.AppendLine('SET FOREIGN_KEY_CHECKS=1;')
  $file = "d:\EDOP_QY\EDOP_DWX\.tmp_sync\create_tables_$db.sql"
  [System.IO.File]::WriteAllText($file, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
  Write-Host "$db -> $made tables -> $file"
}
Write-Host 'DONE'
