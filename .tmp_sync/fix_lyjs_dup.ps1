$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInventoryServiceImpl.java'
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$bad = "    @Override`r`n    @Override`r`n    public List<com.ruoyi.wms.domain.WmsInventorySummary> selectInventorySummaryList"
$good = "    @Override`r`n    public List<com.ruoyi.wms.domain.WmsInventorySummary> selectInventorySummaryList"
if ($t.Contains($bad)) { $t = $t.Replace($bad, $good); [System.IO.File]::WriteAllText($p, $t, $enc); Write-Host 'OK fixed dup override' }
else { Write-Host 'WARN pattern' }
# 恢复 selectInventoryById 的 @Override
$bad2 = "    }`r`n`r`n    public WmsInventory selectInventoryById(Long inventoryId)"
$good2 = "    }`r`n`r`n    @Override`r`n    public WmsInventory selectInventoryById(Long inventoryId)"
if ($t.Contains($bad2)) { $t = $t.Replace($bad2, $good2); [System.IO.File]::WriteAllText($p, $t, $enc); Write-Host 'OK restore override' }
else { Write-Host 'WARN pattern2' }
