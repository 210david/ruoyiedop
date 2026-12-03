$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInventoryServiceImpl.java'
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
if ($t.Contains('selectInventorySummaryList')) { Write-Host 'SKIP already'; exit 0 }
$marker = '    public WmsInventory selectInventoryById(Long inventoryId)'
$i = $t.IndexOf($marker)
Write-Host "idx=$i"
if ($i -lt 0) { Write-Host 'WARN marker'; exit 1 }
$nl = "`r`n"
$ins = "    @Override" + $nl +
       "    public List<com.ruoyi.wms.domain.WmsInventorySummary> selectInventorySummaryList(WmsInventory inventory)" + $nl +
       "    {" + $nl +
       "        return wmsInventoryMapper.selectInventorySummaryList(inventory);" + $nl +
       "    }" + $nl + $nl
$t = $t.Substring(0, $i) + $ins + $t.Substring($i)
[System.IO.File]::WriteAllText($p, $t, $enc)
Write-Host 'OK inserted'
