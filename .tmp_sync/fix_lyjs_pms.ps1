$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-pms\src\main\java\com\ruoyi\pms\service\impl\PmsReceiveServiceImpl.java'
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$startMark = "                if (inboundOrder != null)`r`n                {`r`n                    createConsumptionFromReceive(receive, details);"
$s = $t.IndexOf($startMark)
Write-Host "start=$s"
if ($s -lt 0) { Write-Host 'WARN start mark'; exit 1 }
$endMark = "                    log.warn(""收货单 {} 审核通过但未生成入库单：明细中无合格/不合格数量"", receive.getReceiveNo());`r`n                }"
$e = $t.IndexOf($endMark, $s)
Write-Host "end=$e"
if ($e -lt 0) { Write-Host 'WARN end mark'; exit 1 }
$e = $e + $endMark.Length
$nl = "`r`n"
$repl = "                if (inboundOrder != null)" + $nl +
        "                {" + $nl +
        "                    // 将入库单ID写入收货单" + $nl +
        "                    PmsReceive updateReceive = new PmsReceive();" + $nl +
        "                    updateReceive.setReceiveId(receiveId);" + $nl +
        "                    updateReceive.setInboundOrderId(inboundOrder.getOrderId());" + $nl +
        "                    pmsReceiveMapper.updateReceive(updateReceive);" + $nl +
        "                }" + $nl +
        "                else" + $nl +
        "                {" + $nl +
        "                    log.warn(""收货单 {} 审核通过但未生成入库单：明细中无合格/不合格数量"", receive.getReceiveNo());" + $nl +
        "                }"
$t = $t.Substring(0, $s) + $repl + $t.Substring($e)
[System.IO.File]::WriteAllText($p, $t, $enc)
Write-Host 'OK fixed'
