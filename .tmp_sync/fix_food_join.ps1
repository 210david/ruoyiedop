$ErrorActionPreference = 'Stop'
$enc = New-Object System.Text.UTF8Encoding($false)
foreach ($repo in @('E:\AIcode\EDOP\RuoYi\RuoYi-Vue3','D:\EDOP_QY\EDOP_LYJS')) {
  $p = Join-Path $repo 'ruoyi-wms\src\main\resources\mapper\wms\WmsInventoryMapper.xml'
  $t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
  $lines = $t -split "`r?`n"
  $out = @()
  $removed = 0
  foreach ($ln in $lines) {
    if ($ln -match 'LEFT JOIN food_batch fb') { $removed++; continue }
    $out += $ln
  }
  if ($removed -gt 0) {
    [System.IO.File]::WriteAllText($p, ($out -join "`n"), $enc)
    Write-Host "$repo removed $removed food_batch join(s)"
  } else { Write-Host "$repo no food_batch join" }
}
Write-Host 'DONE'
