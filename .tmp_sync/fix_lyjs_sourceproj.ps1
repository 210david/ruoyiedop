$ErrorActionPreference = 'Stop'
$root = 'D:\EDOP_QY\EDOP_LYJS'
$enc = New-Object System.Text.UTF8Encoding($false)
function Read-U8([string]$p) { return [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8) }
function Write-U8([string]$p, [string]$t) { [System.IO.File]::WriteAllText($p, $t, $enc) }
$nl = "`r`n"

# ===== 1. 领域对象补回 sourceProject 字段 =====
$p1 = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\domain\WmsOutboundOrder.java'
$t1 = Read-U8 $p1
if (-not $t1.Contains('sourceProjectId')) {
  $markerField = "    /** 删除标志 */`r`n    private String delFlag;"
  $insField = "    /** ★ 来源项目ID（PJM联动） */`r`n    private Long sourceProjectId;`r`n`r`n    /** ★ 来源项目编号（PJM联动） */`r`n    private String sourceProjectNo;`r`n`r`n" + $markerField
  $t1 = $t1.Replace($markerField, $insField)
  $markerAcc = "    public String getDelFlag() { return delFlag; }"
  $insAcc = "    public Long getSourceProjectId() { return sourceProjectId; }`r`n    public void setSourceProjectId(Long sourceProjectId) { this.sourceProjectId = sourceProjectId; }`r`n    public String getSourceProjectNo() { return sourceProjectNo; }`r`n    public void setSourceProjectNo(String sourceProjectNo) { this.sourceProjectNo = sourceProjectNo; }`r`n" + $markerAcc
  $t1 = $t1.Replace($markerAcc, $insAcc)
  Write-U8 $p1 $t1
  Write-Host 'OK domain fields'
} else { Write-Host 'SKIP domain' }

# ===== 2. XML 补回 source_project 列 =====
$p2 = Join-Path $root 'ruoyi-wms\src\main\resources\mapper\wms\WmsOutboundOrderMapper.xml'
$t2 = Read-U8 $p2
if (-not $t2.Contains('source_project_id')) { Write-Host 'WARN xml no source_project_id (unexpected)' }

$rm = '        <result property="redFlag"       column="red_flag"/>'
if (-not $t2.Contains('<result property="sourceProjectId"')) {
  $t2 = $t2.Replace($rm, '        <result property="sourceProjectId" column="source_project_id"/>' + $nl + '        <result property="sourceProjectNo" column="source_project_no"/>' + $nl + $rm)
  Write-Host 'OK xml resultMap'
}
$vo = '               o.total_qty, o.red_flag, o.red_ref_no, o.del_flag, o.create_by, o.create_time, o.update_by, o.update_time, o.remark'
if ($t2.Contains($vo)) {
  $t2 = $t2.Replace($vo, '               o.total_qty, o.source_project_id, o.source_project_no, o.red_flag, o.red_ref_no, o.del_flag, o.create_by, o.create_time, o.update_by, o.update_time, o.remark')
  Write-Host 'OK xml selectVo'
}
$upd = '            <if test="totalQty != null">total_qty = #{totalQty},</if>'
if ($t2.Contains($upd)) {
  $t2 = $t2.Replace($upd, $upd + $nl + '            <if test="sourceProjectId != null">source_project_id = #{sourceProjectId},</if>' + $nl + '            <if test="sourceProjectNo != null">source_project_no = #{sourceProjectNo},</if>')
  Write-Host 'OK xml update'
}
Write-U8 $p2 $t2
Write-Host 'DONE'
