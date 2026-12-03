$ErrorActionPreference = 'Stop'
$root = 'D:\EDOP_QY\EDOP_LYJS'
$enc = New-Object System.Text.UTF8Encoding($false)

function Read-U8([string]$p) { return [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8) }
function Write-U8([string]$p, [string]$t) { [System.IO.File]::WriteAllText($p, $t, $enc) }

# 1. Controller summary 修复
$p1 = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\controller\WmsInventoryController.java'
$t1 = Read-U8 $p1
$old1 = @'
    public TableDataInfo summary(WmsInventory inventory)
    {
        if (SecurityUtils.hasPermi(PERMI_AMOUNT))
        {
            amountService.fillAmount(list);
        }
    }
'@
$new1 = @'
    public TableDataInfo summary(WmsInventory inventory)
    {
        startPage();
        List<com.ruoyi.wms.domain.WmsInventorySummary> list = wmsInventoryService.selectInventorySummaryList(inventory);
        return getDataTable(list);
    }
'@
if ($t1.Contains($old1)) { $t1 = $t1.Replace($old1, $new1); Write-U8 $p1 $t1; Write-Host 'OK controller summary' }
elseif ($t1.Contains('selectInventorySummaryList')) { Write-Host 'SKIP controller already fixed' }
else { Write-Host 'WARN controller pattern not found' }

# 2. 接口
$p2 = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\IWmsInventoryService.java'
$t2 = Read-U8 $p2
if (-not $t2.Contains('selectInventorySummaryList')) {
  $t2 = $t2.Replace(
    '    public List<WmsInventory> selectInventoryList(WmsInventory inventory);',
    "    public List<WmsInventory> selectInventoryList(WmsInventory inventory);`r`n    /** 按物料+仓库汇总（管理视角，展开可看批次明细） */`r`n    public List<com.ruoyi.wms.domain.WmsInventorySummary> selectInventorySummaryList(WmsInventory inventory);")
  Write-U8 $p2 $t2; Write-Host 'OK service interface'
} else { Write-Host 'SKIP service interface' }

# 3. 实现类
$p3 = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInventoryServiceImpl.java'
$t3 = Read-U8 $p3
if (-not $t3.Contains('selectInventorySummaryList')) {
  $t3 = $t3.Replace(
@'
    @Override
    public WmsInventory selectInventoryById(Long inventoryId)
'@,
@'
    @Override
    public List<com.ruoyi.wms.domain.WmsInventorySummary> selectInventorySummaryList(WmsInventory inventory)
    {
        return wmsInventoryMapper.selectInventorySummaryList(inventory);
    }

    @Override
    public WmsInventory selectInventoryById(Long inventoryId)
'@)
  Write-U8 $p3 $t3; Write-Host 'OK service impl'
} else { Write-Host 'SKIP service impl' }

# 4. Mapper 接口
$p4 = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\mapper\WmsInventoryMapper.java'
$t4 = Read-U8 $p4
if (-not $t4.Contains('selectInventorySummaryList')) {
  $t4 = $t4.Replace(
    '    public List<WmsInventory> selectInventoryList(WmsInventory inventory);',
    "    public List<WmsInventory> selectInventoryList(WmsInventory inventory);`r`n    /** 按物料+仓库汇总 */`r`n    public List<com.ruoyi.wms.domain.WmsInventorySummary> selectInventorySummaryList(WmsInventory inventory);")
  Write-U8 $p4 $t4; Write-Host 'OK mapper'
} else { Write-Host 'SKIP mapper' }

# 5. XML
$p5 = Join-Path $root 'ruoyi-wms\src\main\resources\mapper\wms\WmsInventoryMapper.xml'
$t5 = Read-U8 $p5
if (-not $t5.Contains('selectInventorySummaryList')) {
  $marker = '    <select id="selectInventoryById"'
  $block = @'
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

'@
  if ($t5.Contains($marker)) {
    $t5 = $t5.Replace($marker, $block + $marker)
    Write-U8 $p5 $t5; Write-Host 'OK xml'
  } else { Write-Host 'WARN xml marker not found' }
} else { Write-Host 'SKIP xml' }

Write-Host 'DONE'
