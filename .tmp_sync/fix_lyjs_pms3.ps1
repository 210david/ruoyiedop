$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-pms\src\main\java\com\ruoyi\pms\service\impl\PmsReceiveServiceImpl.java'
$enc = New-Object System.Text.UTF8Encoding($false)
$lines = [System.IO.File]::ReadAllLines($p, [System.Text.Encoding]::UTF8)
$i = -1
for ($k=0; $k -lt $lines.Count; $k++) { if ($lines[$k].Contains('createReceiveInboundOrder(receive, details);')) { $i = $k; break } }
Write-Host "i=$i"
if ($i -lt 3) { Write-Host 'WARN i'; exit 1 }
if (-not $lines[$i+1].Trim().Equals('if (inboundOrder != null)')) { Write-Host 'WARN next not if'; exit 1 }
if (-not $lines[$i+2].Trim().Equals('{')) { Write-Host 'WARN next not brace'; exit 1 }
$j = -1
for ($k=$i+3; $k -lt $lines.Count; $k++) { if ($lines[$k].Trim().Equals('}')) { $j = $k; break } }
Write-Host "j=$j"
if ($j -lt 0) { Write-Host 'WARN j'; exit 1 }
$before = @()
if ($i - 1 -ge 0) { $before = $lines[0..($i-1)] }
$mid = @()
for ($k=$i+3; $k -lt $j; $k++) {
  $ln = $lines[$k]
  if ($ln.StartsWith('    ')) { $ln = $ln.Substring(4) }
  $mid += $ln
}
$after = @()
if ($j + 1 -lt $lines.Count) { $after = $lines[($j+1)..($lines.Count-1)] }
[System.IO.File]::WriteAllLines($p, ($before + $mid + $after), $enc)
Write-Host 'OK fixed nested duplicate'
