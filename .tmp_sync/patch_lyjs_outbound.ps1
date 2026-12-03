$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsOutboundOrderServiceImpl.java'
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$startMark = '        // 换批校验'
$endMark = '        // 锁定库存：将各明细的计划数量从可用库存移入锁定库存（含FEFO拆行明细）'
$s = $t.IndexOf($startMark)
$e = $t.IndexOf($endMark)
Write-Host "start=$s end=$e"
if ($s -ge 0 -and $e -gt $s) {
  $nl = "`r`n"
  $repl = "        // 回写出库明细（lyjs 无批次管理，跳换批校验）" + $nl +
          "        for (WmsOutboundOrderDetail d : fefoDetails)" + $nl +
          "        {" + $nl +
          "            if (d.getDetailId() != null)" + $nl +
          "            {" + $nl +
          "                wmsOutboundOrderMapper.updateOutboundDetail(d);" + $nl +
          "            }" + $nl +
          "        }" + $nl
  $t = $t.Substring(0, $s) + $repl + $t.Substring($e)
  [System.IO.File]::WriteAllText($p, $t, $enc)
  Write-Host 'OK replaced'
} else { Write-Host 'WARN marks' }
