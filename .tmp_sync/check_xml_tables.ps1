$ErrorActionPreference = 'Continue'
$pairs = @(
  @('D:\EDOP_QY\EDOP_CFSP\EDOP_CFSP_KF','ruoyi_cfsp'),
  @('D:\EDOP_QY\EDOP_YDDF','ruoyi_yddf'),
  @('D:\EDOP_QY\EDOP_LYJS','ruoyi_lyjs'),
  @('D:\EDOP_QY\EDOP_YHNY','ruoyi_yhny'),
  @('D:\EDOP_QY\EDOP_YLSP','ruoyi_ylsp'),
  @('E:\AIcode\EDOP\RuoYi\RuoYi-Vue3','ry-vue')
)
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
foreach ($pair in $pairs) {
  $repo = $pair[0]; $db = $pair[1]
  $tables = & $mysql -u root -pZBrj@2026 -N -e "SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA='$db';" 2>$null
  $set = @{}; foreach ($t in $tables) { $set[$t.Trim()] = $true }
  $xmls = Get-ChildItem -Path (Join-Path $repo 'ruoyi-wms\src\main\resources'),(Join-Path $repo 'ruoyi-mk\src\main\resources'),(Join-Path $repo 'ruoyi-pms\src\main\resources') -Recurse -Filter *.xml -ErrorAction SilentlyContinue
  $missing = @{}
  foreach ($x in $xmls) {
    $txt = [System.IO.File]::ReadAllText($x.FullName, [System.Text.Encoding]::UTF8)
    foreach ($m in [regex]::Matches($txt, '(?i)\b(?:from|join|into|update)\s+([a-z_][a-z0-9_]*)\b')) {
      $t = $m.Groups[1].Value.ToLower()
      if ($t -in @('select','where','set','dual','values')) { continue }
      if (-not $t.Contains('_')) { continue }
      if (-not $set.ContainsKey($t)) { $missing[$t] = $true }
    }
  }
  Write-Host "=== $repo ($db) missing referenced tables: $($missing.Keys.Count) ==="
  $missing.Keys | Sort-Object | ForEach-Object { Write-Host "  $_" }
}
Write-Host 'DONE'
