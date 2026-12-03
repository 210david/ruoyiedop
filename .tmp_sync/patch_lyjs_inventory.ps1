$ErrorActionPreference = 'Stop'
$repo = 'D:\EDOP_QY\EDOP_LYJS'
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

# 1. 库存控制器 summary 方法体修复
$p = Join-Path $repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\controller\WmsInventoryController.java'
$o = Load $p
Rep $o @'
    public TableDataInfo summary(WmsInventory inventory)
    {
        if (SecurityUtils.hasPermi(PERMI_AMOUNT))
        {
            amountService.fillAmount(list);
        }
    }
'@ @'
    public TableDataInfo summary(WmsInventory inventory)
    {
        startPage();
        List<WmsInventorySummary> list = wmsInventoryService.selectInventorySummaryList(inventory);
        return getDataTable(list);
    }
'@ 'controller summary'
Rep $o 'import com.ruoyi.wms.domain.WmsInventory;' 'import com.ruoyi.wms.domain.WmsInventory;
import com.ruoyi.wms.domain.WmsInventorySummary;' 'controller import summary'
Save $o

# 2. 库存服务接口
$p = Join-Path $repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\IWmsInventoryService.java'
$o = Load $p
Rep $o '    public WmsInventory selectInventoryById(Long inventoryId);' '    public WmsInventory selectInventoryById(Long inventoryId);
    /** 按物料+仓库汇总查询（管理视角） */
    public java.util.List<com.ruoyi.wms.domain.WmsInventorySummary> selectInventorySummaryList(WmsInventory inventory);' 'iface summary'
Save $o

# 3. 库存服务实现
$p = Join-Path $repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInventoryServiceImpl.java'
$o = Load $p
Rep $o @'
    public WmsInventory selectInventoryById(Long inventoryId)
    {
        return wmsInventoryMapper.selectInventoryById(inventoryId);
    }
'@ @'
    public WmsInventory selectInventoryById(Long inventoryId)
    {
        return wmsInventoryMapper.selectInventoryById(inventoryId);
    }

    @Override
    public java.util.List<com.ruoyi.wms.domain.WmsInventorySummary> selectInventorySummaryList(WmsInventory inventory)
    {
        return wmsInventoryMapper.selectInventorySummaryList(inventory);
    }
'@ 'impl summary'
Save $o

# 4. 库存 Mapper
$p = Join-Path $repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\mapper\WmsInventoryMapper.java'
$o = Load $p
Rep $o '    public WmsInventory selectInventoryById(Long inventoryId);' '    public WmsInventory selectInventoryById(Long inventoryId);
    /** 按物料+仓库汇总查询 */
    public java.util.List<com.ruoyi.wms.domain.WmsInventorySummary> selectInventorySummaryList(WmsInventory inventory);' 'mapper summary'
Save $o

# 5. 库存 Mapper XML
$p = Join-Path $repo 'ruoyi-wms\src\main\resources\mapper\wms\WmsInventoryMapper.xml'
$o = Load $p
Rep $o '    <select id="selectInventoryList" parameterType="WmsInventory" resultMap="WmsInventoryResult">' @'
    <resultMap type="com.ruoyi.wms.domain.WmsInventorySummary" id="WmsInventorySummaryResult">
        <result property="materialId"    column="material_id"/>
        <result property="warehouseId"   column="warehouse_id"/>
        <result property="materialCode"  column="material_code"/>
        <result property="materialName"  column="material_name"/>
        <result property="specModel"     column="spec_model"/>
        <result property="unit"          column="unit"/>
        <result property="warehouseName" column="warehouse_name"/>
        <result property="totalQty"      column="total_qty"/>
        <result property="totalLockQty"  column="total_lock_qty"/>
        <result property="batchCount"    column="batch_count"/>
        <result property="minExpiryDate" column="min_expiry_date"/>
    </resultMap>

    <select id="selectInventoryList" parameterType="WmsInventory" resultMap="WmsInventoryResult">
'@ 'xml resultMap summary'
Rep $o '    <select id="selectInventoryById" parameterType="Long" resultMap="WmsInventoryResult">' @'
    <select id="selectInventorySummaryList" parameterType="WmsInventory" resultMap="WmsInventorySummaryResult">
        SELECT i.material_id, i.warehouse_id, m.material_code, m.material_name, m.spec_model, m.unit,
               w.warehouse_name,
               SUM(i.qty) AS total_qty, SUM(i.lock_qty) AS total_lock_qty,
               COUNT(*) AS batch_count, MIN(CASE WHEN i.expiry_date IS NOT NULL AND i.qty > 0 THEN i.expiry_date END) AS min_expiry_date
        FROM wms_inventory i
        LEFT JOIN wms_material m ON i.material_id = m.material_id
        LEFT JOIN wms_warehouse w ON i.warehouse_id = w.warehouse_id
        <where>
            i.del_flag = '0'
            <if test="materialId != null"> AND i.material_id = #{materialId}</if>
            <if test="materialCode != null and materialCode != ''"> AND m.material_code LIKE CONCAT('%', #{materialCode}, '%')</if>
            <if test="materialName != null and materialName != ''"> AND m.material_name LIKE CONCAT('%', #{materialName}, '%')</if>
            <if test="specModel != null and specModel != ''"> AND m.spec_model LIKE CONCAT('%', #{specModel}, '%')</if>
            <if test="warehouseId != null"> AND i.warehouse_id = #{warehouseId}</if>
            <if test="batchNo != null and batchNo != ''"> AND i.batch_no LIKE CONCAT('%', #{batchNo}, '%')</if>
            <if test="params.hideZero == null or params.hideZero != 'true'"> AND (i.qty > 0 OR i.lock_qty > 0)</if>
            <if test="params.beginUpdateTime != null and params.beginUpdateTime != ''"> AND DATE(i.update_time) &gt;= #{params.beginUpdateTime}</if>
            <if test="params.endUpdateTime != null and params.endUpdateTime != ''"> AND DATE(i.update_time) &lt;= #{params.endUpdateTime}</if>
        </where>
        GROUP BY i.material_id, i.warehouse_id, m.material_code, m.material_name, m.spec_model, m.unit, w.warehouse_name
        ORDER BY m.material_code ASC, i.warehouse_id ASC
    </select>

    <select id="selectInventoryById" parameterType="Long" resultMap="WmsInventoryResult">
'@ 'xml select summary'
Save $o

# 6. 入库接口恢复 3 参 doReceive
$p = Join-Path $repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\IWmsInboundOrderService.java'
$o = Load $p
Rep $o @'
    public int doReceive(Long orderId, Long detailId, java.math.BigDecimal receivedQty,
                         java.util.Date productionDate, java.util.Date expiryDate, String extBatchNo);
'@ '    public int doReceive(Long orderId, Long detailId, java.math.BigDecimal receivedQty);' 'iface doReceive'
Save $o

# 7. 入库实现内部调用
$p = Join-Path $repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInboundOrderServiceImpl.java'
$o = Load $p
Rep $o 'doReceive(orderId, d.getDetailId(), remain, null, null, null);' 'doReceive(orderId, d.getDetailId(), remain);' 'impl doReceive call'
Save $o

# 8. 出库实现去除 FEFO 换批校验
$p = Join-Path $repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsOutboundOrderServiceImpl.java'
$o = Load $p
Rep $o @'
        List<WmsOutboundOrderDetail> fefoDetails = new java.util.ArrayList<>(details);
        for (WmsOutboundOrderDetail d : fefoDetails)
        {
            allocateBatchIfNeeded(order, d, fefoDetails, username);
        }
'@ @'
        List<WmsOutboundOrderDetail> fefoDetails = new java.util.ArrayList<>(details);
'@ 'outbound allocate loop'
Rep $o @'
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
'@ @'
        // 回写明细（含库位归一结果）
        for (WmsOutboundOrderDetail d : fefoDetails)
        {
'@ 'outbound change block'
Save $o

Write-Output 'PATCH LYJS INVENTORY OK'
