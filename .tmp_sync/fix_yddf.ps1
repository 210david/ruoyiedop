$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_YDDF\ruoyi-mk\src\main\java\com\ruoyi\mk\service\impl\MkQuotationServiceImpl.java'
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$old = '            item.setQuantity(detail.getQuantity());'
$new = '            item.setQuantity(detail.getQuantity() == null ? null : new BigDecimal(detail.getQuantity()));'
if ($t.Contains($old)) { $t = $t.Replace($old, $new); [System.IO.File]::WriteAllText($p, $t, $enc); Write-Host 'OK quantity convert' }
else { Write-Host 'WARN not found' }
