$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-ui\src\views\wms\inventory\index.vue'
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$dup = "import { checkPermi } from '@/utils/permission'`r`nimport { formatAmount } from '@/composables/useDetailCard'`r`n"
# 只删除第二次出现的重复两行
$first = $t.IndexOf($dup)
if ($first -ge 0) {
  $second = $t.IndexOf($dup, $first + $dup.Length)
  if ($second -ge 0) {
    $t = $t.Remove($second, $dup.Length)
    [System.IO.File]::WriteAllText($p, $t, $enc)
    Write-Host 'OK removed duplicate import block'
  } else { Write-Host 'WARN second not found (maybe LF)' }
} else { Write-Host 'WARN pattern LF check'; 
  $dup2 = "import { checkPermi } from '@/utils/permission'`nimport { formatAmount } from '@/composables/useDetailCard'`n"
  $f2 = $t.IndexOf($dup2)
  if ($f2 -ge 0) { $s2 = $t.IndexOf($dup2, $f2 + $dup2.Length); if ($s2 -ge 0) { $t = $t.Remove($s2, $dup2.Length); [System.IO.File]::WriteAllText($p, $t, $enc); Write-Host 'OK removed duplicate (LF)' } }
}
