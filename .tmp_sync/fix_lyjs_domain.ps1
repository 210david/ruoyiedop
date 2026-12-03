$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-wms\src\main\java\com\ruoyi\wms\domain\WmsOutboundOrder.java'
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
if ($t.Contains('private Long sourceProjectId;')) { Write-Host 'SKIP already'; exit 0 }
$nl = "`n"
if ($t.Contains("`r`n")) { $nl = "`r`n" }
Write-Host "nl=[$($nl -replace "`r",'R' -replace "`n",'N')]"
$marker = '    /** 删除标志 */'
$i = $t.IndexOf($marker)
Write-Host "idx=$i"
if ($i -lt 0) { Write-Host 'WARN marker'; exit 1 }
$ins = '    /** ★ 来源项目ID（PJM联动） */' + $nl +
       '    private Long sourceProjectId;' + $nl + $nl +
       '    /** ★ 来源项目编号（PJM联动） */' + $nl +
       '    private String sourceProjectNo;' + $nl + $nl
$t = $t.Substring(0, $i) + $ins + $t.Substring($i)
[System.IO.File]::WriteAllText($p, $t, $enc)
Write-Host 'OK fields inserted'
