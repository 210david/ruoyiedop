$ErrorActionPreference='Stop'
$Repo='D:\EDOP_QY\EDOP_LYJS'

function Load([string]$p){
    $b=[System.IO.File]::ReadAllBytes($p)
    $hasBom=($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    $enc=New-Object System.Text.UTF8Encoding($hasBom)
    @{ P=$p; T=$enc.GetString($b); E=$enc }
}
function Save($o){ [System.IO.File]::WriteAllText($o.P,$o.T,$o.E) }
function Rep($o,[string]$old,[string]$new,[string]$label){
    if(-not $o.T.Contains($old)){ throw "NOT FOUND: $label" }
    $o.T = $o.T.Replace($old,$new)
}

# ---------- A. WmsInventoryMapper.java ----------
$p=Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\mapper\WmsInventoryMapper.java'
$o=Load $p
Rep $o "import java.util.List;`r`nimport com.ruoyi.wms.domain.WmsInventory;" "import java.util.List;`r`nimport java.util.Map;`r`nimport org.apache.ibatis.annotations.Param;`r`nimport com.ruoyi.wms.domain.WmsInventory;" 'mapper import'
Rep $o "    public List<WmsInventory> selectAvailableInventory(Long materialId, Long warehouseId, String batchNo);" "    public List<WmsInventory> selectAvailableInventory(Long materialId, Long warehouseId, String batchNo);`r`n    /** ★ 按物料批量汇总各仓库可用库存（PJM 项目采购库存检查用），返回 materialId/warehouseId/warehouseName/availQty */`r`n    public List<Map<String, Object>> selectStockSummaryByMaterialIds(@Param(`"materialIds`") List<Long> materialIds);" 'mapper method'
Save $o

# ---------- B. IWmsInventoryService.java ----------
$p=Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\IWmsInventoryService.java'
$o=Load $p
Rep $o "import java.util.List;" "import java.util.List;`r`nimport java.util.Map;" 'svc import Map'
Rep $o "    public WmsInventory selectInventoryById(Long inventoryId);" "    public WmsInventory selectInventoryById(Long inventoryId);`r`n    /** ★ 按物料批量汇总各仓库可用库存（PJM 项目采购库存检查用） */`r`n    public List<Map<String, Object>> selectStockSummaryByMaterialIds(List<Long> materialIds);" 'svc method'
Save $o

# ---------- C. WmsInventoryServiceImpl.java ----------
$p=Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInventoryServiceImpl.java'
$o=Load $p
Rep $o "import java.math.BigDecimal;`r`nimport java.util.Date;" "import java.math.BigDecimal;`r`nimport java.util.ArrayList;`r`nimport java.util.Date;" 'impl import ArrayList'
Rep $o "import java.util.List;`r`nimport org.springframework.beans.factory.annotation.Autowired;" "import java.util.List;`r`nimport java.util.Map;`r`nimport org.springframework.beans.factory.annotation.Autowired;" 'impl import Map'
Rep $o "    public WmsInventory selectInventoryById(Long inventoryId)`r`n    {`r`n        return wmsInventoryMapper.selectInventoryById(inventoryId);`r`n    }" "    public WmsInventory selectInventoryById(Long inventoryId)`r`n    {`r`n        return wmsInventoryMapper.selectInventoryById(inventoryId);`r`n    }`r`n`r`n    @Override`r`n    public List<Map<String, Object>> selectStockSummaryByMaterialIds(List<Long> materialIds)`r`n    {`r`n        if (materialIds == null || materialIds.isEmpty())`r`n        {`r`n            return new ArrayList<>();`r`n        }`r`n        return wmsInventoryMapper.selectStockSummaryByMaterialIds(materialIds);`r`n    }" 'impl method'
Save $o

# ---------- D. WmsInventoryMapper.xml ----------
$p=Join-Path $Repo 'ruoyi-wms\src\main\resources\mapper\wms\WmsInventoryMapper.xml'
$o=Load $p
$block=@'
    <!-- ★ 按物料批量汇总各仓库可用库存（PJM 项目采购库存检查用） -->
    <select id="selectStockSummaryByMaterialIds" resultType="java.util.HashMap">
        SELECT i.material_id AS materialId, i.warehouse_id AS warehouseId,
               w.warehouse_name AS warehouseName, SUM(i.qty) AS availQty
        FROM wms_inventory i
        LEFT JOIN wms_warehouse w ON i.warehouse_id = w.warehouse_id
        WHERE i.material_id IN
        <foreach item="id" collection="materialIds" open="(" separator="," close=")">#{id}</foreach>
        AND i.qty > 0 AND (i.del_flag IS NULL OR i.del_flag != '2')
        GROUP BY i.material_id, i.warehouse_id, w.warehouse_name
        ORDER BY i.material_id, i.warehouse_id
    </select>

'@ -replace "`n","`r`n"
$o.T=$o.T.Replace("    <select id=`"selectInventoryForUpdate`"", $block+"    <select id=`"selectInventoryForUpdate`"")
Save $o

# ---------- E. PmsPurchaseRequest.java ----------
$p=Join-Path $Repo 'ruoyi-pms\src\main\java\com\ruoyi\pms\domain\PmsPurchaseRequest.java'
$o=Load $p
Rep $o "    /** 期望交货日期 */" "    /** 采购类型（1正常采购 2零散采购） */`r`n    @Excel(name = `"采购类型`", readConverterExp = `"1=正常采购,2=零散采购`")`r`n    private String purchaseType;`r`n`r`n    /** 期望交货日期 */" 'req field purchaseType'
Rep $o "    /** 删除标志 */" "    /** ★ 来源项目ID（PJM 联动） */`r`n    private Long sourceProjectId;`r`n`r`n    /** ★ 来源项目编号（PJM 联动） */`r`n    private String sourceProjectNo;`r`n`r`n    /** 删除标志 */" 'req fields project'
Rep $o "    public void setPriority(String priority) { this.priority = priority; }" "    public void setPriority(String priority) { this.priority = priority; }`r`n    public String getPurchaseType() { return purchaseType; }`r`n    public void setPurchaseType(String purchaseType) { this.purchaseType = purchaseType; }" 'req accessor purchaseType'
Rep $o "    public void setPlanNo(String planNo) { this.planNo = planNo; }" "    public void setPlanNo(String planNo) { this.planNo = planNo; }`r`n    public Long getSourceProjectId() { return sourceProjectId; }`r`n    public void setSourceProjectId(Long sourceProjectId) { this.sourceProjectId = sourceProjectId; }`r`n    public String getSourceProjectNo() { return sourceProjectNo; }`r`n    public void setSourceProjectNo(String sourceProjectNo) { this.sourceProjectNo = sourceProjectNo; }" 'req accessors project'
Save $o

# ---------- F. PmsPurchaseRequestMapper.xml ----------
$p=Join-Path $Repo 'ruoyi-pms\src\main\resources\mapper\pms\PmsPurchaseRequestMapper.xml'
$o=Load $p
Rep $o "        <result property=`"planNo`"         column=`"plan_no`"/>" "        <result property=`"planNo`"         column=`"plan_no`"/>`r`n        <result property=`"purchaseType`"   column=`"purchase_type`"/>`r`n        <result property=`"sourceProjectId`"  column=`"source_project_id`"/>`r`n        <result property=`"sourceProjectNo`"  column=`"source_project_no`"/>" 'xml resultMap'
Rep $o "               plan_id, plan_no,`r`n               del_flag, create_by, create_time, update_by, update_time, remark" "               plan_id, plan_no, source_project_id, source_project_no,`r`n               purchase_type,`r`n               del_flag, create_by, create_time, update_by, update_time, remark" 'xml selectVo'
Rep $o "            <if test=`"deptId != null`"> AND dept_id = #{deptId}</if>" "            <if test=`"deptId != null`"> AND dept_id = #{deptId}</if>`r`n            <if test=`"sourceProjectId != null`"> AND source_project_id = #{sourceProjectId}</if>`r`n            <if test=`"sourceProjectNo != null and sourceProjectNo != ''`"> AND source_project_no LIKE CONCAT('%', #{sourceProjectNo}, '%')</if>`r`n            <if test=`"purchaseType != null and purchaseType != ''`"> AND purchase_type = #{purchaseType}</if>" 'xml where'
Rep $o "            plan_id, plan_no,`r`n            del_flag, create_by, create_time, remark" "            plan_id, plan_no, source_project_id, source_project_no,`r`n            purchase_type,`r`n            del_flag, create_by, create_time, remark" 'xml insert cols'
Rep $o "            #{planId}, #{planNo},`r`n            #{delFlag}, #{createBy}, sysdate(), #{remark}" "            #{planId}, #{planNo}, #{sourceProjectId}, #{sourceProjectNo},`r`n            #{purchaseType},`r`n            #{delFlag}, #{createBy}, sysdate(), #{remark}" 'xml insert vals'
Rep $o "            <if test=`"planNo != null`">plan_no = #{planNo},</if>" "            <if test=`"planNo != null`">plan_no = #{planNo},</if>`r`n            <if test=`"sourceProjectId != null`">source_project_id = #{sourceProjectId},</if>`r`n            <if test=`"sourceProjectNo != null`">source_project_no = #{sourceProjectNo},</if>`r`n            <if test=`"purchaseType != null`">purchase_type = #{purchaseType},</if>" 'xml update'
Save $o

Write-Output 'LYJS MERGE OK'
