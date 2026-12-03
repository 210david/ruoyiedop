param([Parameter(Mandatory=$true)][string]$Repo)
$ErrorActionPreference = 'Stop'

function Get-Text([string]$p) {
    if (-not (Test-Path $p)) { throw "NOT FOUND: $p" }
    $bytes = [System.IO.File]::ReadAllBytes($p)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    $enc = New-Object System.Text.UTF8Encoding($hasBom)
    return @{ Text = $enc.GetString($bytes); Enc = $enc }
}
function Save-Text([string]$p, $obj) {
    [System.IO.File]::WriteAllText($p, $obj.Text, $obj.Enc)
}
function Req([string]$text, [string]$pattern, [string]$replacement, [string]$label, [switch]$Singleline) {
    $opt = [System.Text.RegularExpressions.RegexOptions]::Multiline
    if ($Singleline) { $opt = $opt -bor [System.Text.RegularExpressions.RegexOptions]::Singleline }
    $rx = New-Object System.Text.RegularExpressions.Regex($pattern, $opt)
    if (-not $rx.IsMatch($text)) { throw "PATTERN NOT MATCHED [$label]" }
    return $rx.Replace($text, $replacement)
}
function Remove-FoodField([string]$text, [string]$fieldType, [string]$label) {
    $pattern = "    @Autowired\r?\n    private " + [regex]::Escape($fieldType) + "\s+\w+;\r?\n\r?\n"
    return Req $text $pattern "" "$label/field"
}
function Remove-FoodImports([string]$text, [string]$label) {
    $t = Req $text "(?m)^import com\.ruoyi\.food\.[^\r\n]*\r?\n" "" "$label/import"
    return $t
}

# 1. WmsInventoryServiceImpl
$p = Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInventoryServiceImpl.java'
$o = Get-Text $p
$t = Remove-FoodImports $o.Text 'WmsInventoryServiceImpl'
$t = Remove-FoodField $t 'IFoodBatchStockService' 'WmsInventoryServiceImpl'
$t = Req $t "(?m)^[ \t]*(//[^\r\n]*批次库存双写同步[^\r\n]*|foodBatchStockService\.[^\r\n]*)\r?\n" "" 'WmsInventoryServiceImpl/calls'
$o.Text = $t; Save-Text $p $o

# 2. WmsOutboundOrderController
$p = Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\controller\WmsOutboundOrderController.java'
$o = Get-Text $p
$t = Remove-FoodImports $o.Text 'WmsOutboundOrderController'
$t = Remove-FoodField $t 'IFoodBatchStockService' 'WmsOutboundOrderController'
$t = Req $t "[ \t]*FoodFefoPlan plan = foodBatchStockService\.planFefo\(materialId, warehouseId, qty\);\r?\n[ \t]*return AjaxResult\.success\(plan\);" "        return AjaxResult.success(null);" 'WmsOutboundOrderController/fefo'
$t = Req $t "[ \t]*return AjaxResult\.success\(foodBatchStockService\.listShippableBatches\(materialId, warehouseId\)\);" "        return AjaxResult.success(java.util.Collections.emptyList());" 'WmsOutboundOrderController/shippable'
$o.Text = $t; Save-Text $p $o

# 3. WmsInboundOrderServiceImpl
$p = Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInboundOrderServiceImpl.java'
$o = Get-Text $p
$t = Remove-FoodImports $o.Text 'WmsInboundOrderServiceImpl'
$t = Remove-FoodField $t 'IFoodBatchService' 'WmsInboundOrderServiceImpl'
$t = Req $t "(?m)^[ \t]*ensureInboundBatch\(order, target\);\r?\n" "" 'WmsInboundOrderServiceImpl/call'
$t = Req $t "    /\*\*\r?\n     \* 效期管理物料收货批次处理:?[\s\S]*?foodBatchService\.insertBatch\(batch\);[\s\S]*?\r?\n    \}\r?\n" "" 'WmsInboundOrderServiceImpl/method' -Singleline
$o.Text = $t; Save-Text $p $o

# 4. WmsOutboundOrderServiceImpl
$p = Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsOutboundOrderServiceImpl.java'
$o = Get-Text $p
$t = Remove-FoodImports $o.Text 'WmsOutboundOrderServiceImpl'
$t = Remove-FoodField $t 'IFoodBatchStockService' 'WmsOutboundOrderServiceImpl'
$t = Req $t "[ \t]*if \(StringUtils\.isNotEmpty\(d\.getChangeReason\(\)\) && d\.getBatchNo\(\) != null\)\r?\n[ \t]*\{\r?\n[\s\S]*?foodBatchStockService\.recordAllocLog\([\s\S]*?\r?\n[ \t]*\}\r?\n" "" 'WmsOutboundOrderServiceImpl/allocLog' -Singleline
$t = Req $t "    private void validateDetailsBatchShippable\(WmsOutboundOrder order\)\r?\n    \{[\s\S]*?\r?\n    \}\r?\n" "    private void validateDetailsBatchShippable(WmsOutboundOrder order)`r`n    {`r`n        // 本仓库无食品批次(FEFO)管理，跳过批次可发性校验`r`n    }`r`n" 'WmsOutboundOrderServiceImpl/validate' -Singleline
$t = Req $t "    private void allocateBatchIfNeeded\(WmsOutboundOrder order, WmsOutboundOrderDetail d,[\s\S]*?\r?\n    \}\r?\n" "    private void allocateBatchIfNeeded(WmsOutboundOrder order, WmsOutboundOrderDetail d,`r`n                                       List<WmsOutboundOrderDetail> allDetails, String username)`r`n    {`r`n        // 本仓库无食品批次(FEFO)管理，不做批次自动分配`r`n    }`r`n" 'WmsOutboundOrderServiceImpl/allocate' -Singleline
$o.Text = $t; Save-Text $p $o

# 5. MkShipmentServiceImpl
$p = Join-Path $Repo 'ruoyi-mk\src\main\java\com\ruoyi\mk\service\impl\MkShipmentServiceImpl.java'
$o = Get-Text $p
$t = Remove-FoodImports $o.Text 'MkShipmentServiceImpl'
$t = Remove-FoodField $t 'IFoodBatchStockService' 'MkShipmentServiceImpl'
$t = Req $t "[ \t]*// 校验：出库明细批次三重拦截复核[\s\S]*?(?=[ \t]*// 设置发货信息)" "" 'MkShipmentServiceImpl/validate' -Singleline
$o.Text = $t; Save-Text $p $o

Write-Output "OK: $Repo"
