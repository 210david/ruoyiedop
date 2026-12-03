$ErrorActionPreference = 'Stop'
function Load([string]$p) {
    $b = [System.IO.File]::ReadAllBytes($p)
    $hasBom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    $enc = New-Object System.Text.UTF8Encoding($hasBom)
    @{ P = $p; T = $enc.GetString($b); E = $enc; CRLF = ($enc.GetString($b).Contains("`r`n")) }
}
function Save($o) { [System.IO.File]::WriteAllText($o.P, $o.T, $o.E) }
function Rep($o, [string]$old, [string]$new, [string]$label) {
    $eol = if ($o.CRLF) { "`r`n" } else { "`n" }
    $oldNorm = ($old -replace "`r`n", "`n").Trim("`n")
    $newNorm = ($new -replace "`r`n", "`n")
    $pat = (($oldNorm -split "`n") | ForEach-Object { [regex]::Escape($_) }) -join '\r?\n'
    $rx = New-Object System.Text.RegularExpressions.Regex($pat)
    if (-not $rx.IsMatch($o.T)) { throw "NOT FOUND: $label" }
    $repl = $newNorm -replace "`n", $eol
    $o.T = $rx.Replace($o.T, { param($m) $repl }, 1)
}
function RepText($o, [string]$old, [string]$new, [string]$label) {
    if (-not $o.T.Contains($old)) { return $false }
    $o.T = $o.T.Replace($old, $new)
    return $true
}

$root = 'E:\AIcode\EDOP\RuoYi\RuoYi-Vue3'

# 1. 入库接口恢复 3 参 doReceive
$p = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\IWmsInboundOrderService.java'
$o = Load $p
Rep $o @'
    public int doReceive(Long orderId, Long detailId, java.math.BigDecimal receivedQty,
                         java.util.Date productionDate, java.util.Date expiryDate, String extBatchNo);
'@ '    public int doReceive(Long orderId, Long detailId, java.math.BigDecimal receivedQty);' 'iface doReceive'
Save $o

# 2. 入库实现内部调用
$p = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInboundOrderServiceImpl.java'
$o = Load $p
Rep $o 'doReceive(orderId, d.getDetailId(), remain, null, null, null);' 'doReceive(orderId, d.getDetailId(), remain);' 'impl doReceive call'
Save $o

# 3. 出库实现去除 FEFO 换批校验
$p = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsOutboundOrderServiceImpl.java'
$o = Load $p
$old = @'
        List<WmsOutboundOrderDetail> fefoDetails = new java.util.ArrayList<>(details);
        for (WmsOutboundOrderDetail d : fefoDetails)
        {
            allocateBatchIfNeeded(order, d, fefoDetails, username);
        }
        // FEFO 分配后再归一库位：启用库位的仓库此时必须已确定库位，仓库级仓库统一落到 0
        normalizeDetailLocations(order.getWarehouseId(), fefoDetails, true);
        // 换批校验（与FEFO推荐不一致必须填写换批原因）+ 授权换批留痕 + 回写批次分配结果
        for (WmsOutboundOrderDetail d : fefoDetails)
        {
            if (d.getFefoBatchNo() != null && d.getBatchNo() != null && !d.getFefoBatchNo().equals(d.getBatchNo())
                    && StringUtils.isEmpty(d.getChangeReason()))
            {
                throw new ServiceException("物料【" + (d.getMaterialName() != null ? d.getMaterialName() : "") + "】指定批次 "
                        + d.getBatchNo() + " 与FEFO推荐批次 " + d.getFefoBatchNo()
                        + " 不一致，必须填写换批原因（授权换批留痕）");
            }
            if (StringUtils.isNotEmpty(d.getChangeReason()) && d.getBatchNo() != null)
            {
            }
            if (d.getDetailId() != null)
            {
                wmsOutboundOrderMapper.updateOutboundDetail(d);
            }
        }
'@
$new = @'
        List<WmsOutboundOrderDetail> fefoDetails = new java.util.ArrayList<>(details);
        // 提交前归一明细库位：启用库位的仓库必须已确定库位，仓库级仓库统一落到 0
        normalizeDetailLocations(order.getWarehouseId(), fefoDetails, true);
        // 回写明细（含库位归一结果）
        for (WmsOutboundOrderDetail d : fefoDetails)
        {
            if (d.getDetailId() != null)
            {
                wmsOutboundOrderMapper.updateOutboundDetail(d);
            }
        }
'@
Rep $o $old $new 'outbound fefo block'
Save $o

Write-Output 'FIX MASTER WMS OK'
