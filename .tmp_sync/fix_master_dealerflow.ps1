$ErrorActionPreference = 'Stop'
$p = 'E:\AIcode\EDOP\RuoYi\RuoYi-Vue3\ruoyi-ui\src\views\mk\dealerFlow\index.vue'
$enc = New-Object System.Text.UTF8Encoding($false)
$lines = [System.IO.File]::ReadAllLines($p, [System.Text.Encoding]::UTF8)
$s = -1
for ($k=0; $k -lt $lines.Count-2; $k++) {
  if ($lines[$k].Trim() -eq '</div>' -and $lines[$k+1].Trim() -eq '</el-form-item>' -and $lines[$k+2].Trim() -eq '<el-row>') { $s = $k; break }
}
Write-Host "start=$s"
if ($s -lt 0) { Write-Host 'WARN'; exit 1 }
$e = -1
for ($k=$s; $k -lt $lines.Count; $k++) { if ($lines[$k].Trim() -eq '</el-form>') { $e = $k; break } }
Write-Host "end=$e"
if ($e -lt 0) { Write-Host 'WARN end'; exit 1 }
$block = @('        </section>', '        </div>', '      </el-form>')
$before = @(); if ($s -ge 0) { $before = $lines[0..$s] }
$after = @(); if ($e + 1 -lt $lines.Count) { $after = $lines[($e+1)..($lines.Count-1)] }
[System.IO.File]::WriteAllLines($p, ($before + $block + $after), $enc)
Write-Host 'OK fixed dealerFlow template'
