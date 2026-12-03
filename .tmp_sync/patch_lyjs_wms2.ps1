$ErrorActionPreference = 'Stop'
$root = 'D:\EDOP_QY\EDOP_LYJS'
$enc = New-Object System.Text.UTF8Encoding($false)
function Read-U8([string]$p) { return [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8) }
function Write-U8([string]$p, [string]$t) { [System.IO.File]::WriteAllText($p, $t, $enc) }

# 1. 接口 doReceive 改为 3 参
$p1 = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\IWmsInboundOrderService.java'
$t1 = Read-U8 $p1
$old1 = @'
    public int doReceive(Long orderId, Long detailId, java.math.BigDecimal receivedQty,
                         java.util.Date productionDate, java.util.Date expiryDate, String extBatchNo);
'@
$new1 = '    public int doReceive(Long orderId, Long detailId, java.math.BigDecimal receivedQty);'
if ($t1.Contains($old1)) { $t1 = $t1.Replace($old1, $new1); Write-U8 $p1 $t1; Write-Host 'OK IWmsInboundOrderService' }
elseif ($t1.Contains($new1)) { Write-Host 'SKIP interface' }
else { Write-Host 'WARN interface pattern' }

# 2. batchReceive 内 6 参调用改 3 参
$p2 = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInboundOrderServiceImpl.java'
$t2 = Read-U8 $p2
$old2 = 'doReceive(orderId, d.getDetailId(), remain, null, null, null);'
$new2 = 'doReceive(orderId, d.getDetailId(), remain);'
if ($t2.Contains($old2)) { $t2 = $t2.Replace($old2, $new2); Write-U8 $p2 $t2; Write-Host 'OK batchReceive call' }
else { Write-Host 'SKIP batchReceive call' }

# 3. 出库服务：移除 FEFO 换批校验（lyjs 无批次管理）
$p3 = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsOutboundOrderServiceImpl.java'
$t3 = Read-U8 $p3
$old3 = @'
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
$new3 = @'
        // 回写出库明细（lyjs 无批次管理，跳换批校验）
        for (WmsOutboundOrderDetail d : fefoDetails)
        {
            if (d.getDetailId() != null)
            {
                wmsOutboundOrderMapper.updateOutboundDetail(d);
            }
        }
'@
if ($t3.Contains($old3)) { $t3 = $t3.Replace($old3, $new3); Write-U8 $p3 $t3; Write-Host 'OK outbound fefo block' }
else { Write-Host 'WARN outbound pattern' }

Write-Host 'DONE'
