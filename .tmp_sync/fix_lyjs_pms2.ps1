$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-pms\src\main\java\com\ruoyi\pms\service\impl\PmsReceiveServiceImpl.java'
$enc = New-Object System.Text.UTF8Encoding($false)
$lines = [System.IO.File]::ReadAllLines($p, [System.Text.Encoding]::UTF8)
$i = -1
for ($k=0; $k -lt $lines.Count; $k++) { if ($lines[$k].Contains('createConsumptionFromReceive(receive, details);')) { $i = $k; break } }
Write-Host "i=$i"
if ($i -lt 1) { Write-Host 'WARN i'; exit 1 }
$j = -1
for ($k=$i; $k -lt $lines.Count; $k++) { if ($lines[$k].Contains('审核通过但未生成入库单')) { $j = $k; break } }
Write-Host "j=$j"
if ($j -lt 0) { Write-Host 'WARN j'; exit 1 }
# 确认后面紧跟 }
$j2 = $j + 1
if (-not $lines[$j2].Trim().Equals('}')) { Write-Host 'WARN closing brace not found'; exit 1 }
$block = @(
'                if (inboundOrder != null)',
'                {',
'                    // 将入库单ID写入收货单',
'                    PmsReceive updateReceive = new PmsReceive();',
'                    updateReceive.setReceiveId(receiveId);',
'                    updateReceive.setInboundOrderId(inboundOrder.getOrderId());',
'                    pmsReceiveMapper.updateReceive(updateReceive);',
'                }',
'                else',
'                {',
'                    log.warn("收货单 {} 审核通过但未生成入库单：明细中无合格/不合格数量", receive.getReceiveNo());',
'                }'
)
$before = @()
if ($i - 2 -ge 0) { $before = $lines[0..($i-2)] }
$after = @()
if ($j2 + 1 -lt $lines.Count) { $after = $lines[($j2+1)..($lines.Count-1)] }
$new = $before + $block + $after
[System.IO.File]::WriteAllLines($p, $new, $enc)
Write-Host 'OK fixed by lines'
