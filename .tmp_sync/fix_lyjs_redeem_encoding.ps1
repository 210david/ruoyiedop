$ErrorActionPreference = 'Stop'
$enc = New-Object System.Text.UTF8Encoding($false)
# impl
$p1 = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-mk\src\main\java\com\ruoyi\mk\service\impl\MkRebateServiceImpl.java'
$l1 = [System.IO.File]::ReadAllLines($p1, [System.Text.Encoding]::UTF8)
$l1[449] = '            throw new ServiceException("返利结算单不存在");'
$l1[453] = '            throw new ServiceException("只有待兑现状态的结算单才能兑现");'
$l1[457] = '            throw new ServiceException("兑现方式不能为空");'
[System.IO.File]::WriteAllLines($p1, $l1, $enc)
Write-Host 'OK impl'

# controller
$p2 = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-mk\src\main\java\com\ruoyi\mk\controller\MkRebateController.java'
$l2 = [System.IO.File]::ReadAllLines($p2, [System.Text.Encoding]::UTF8)
for ($i=0; $i -lt $l2.Count; $i++) { if ($l2[$i] -match '@Log\(title = ".*", businessType = BusinessType.UPDATE\)' -and $l2[$i+1] -match 'marketing:rebate:redeem') { $l2[$i] = '    @Log(title = "返利兑现", businessType = BusinessType.UPDATE)'; break } }
[System.IO.File]::WriteAllLines($p2, $l2, $enc)
Write-Host 'OK controller'

# interface
$p3 = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-mk\src\main\java\com\ruoyi\mk\service\IMkRebateService.java'
$l3 = [System.IO.File]::ReadAllLines($p3, [System.Text.Encoding]::UTF8)
for ($i=0; $i -lt $l3.Count; $i++) { if ($l3[$i] -match 'public int redeem\(') { $l3[$i-1] = '    /** 返利兑现 */'; break } }
[System.IO.File]::WriteAllLines($p3, $l3, $enc)
Write-Host 'OK interface'

# api js
$p4 = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-ui\src\api\mk\rebate.js'
$l4 = [System.IO.File]::ReadAllLines($p4, [System.Text.Encoding]::UTF8)
for ($i=0; $i -lt $l4.Count; $i++) { if ($l4[$i] -match 'export function redeemSettle') { $l4[$i-1] = '// 返利兑现（待兑现结算单标记兑现方式）'; break } }
[System.IO.File]::WriteAllLines($p4, $l4, $enc)
Write-Host 'OK api'
