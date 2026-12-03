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
$repo = 'D:\EDOP_QY\EDOP_CFSP\EDOP_CFSP_KF'

# mapper java：恢复 selectChildByParentId
$p = Join-Path $repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\mapper\WmsWarehouseMapper.java'
$o = Load $p
Rep $o @'
    /** 查询子节点数量 */
    public int countChildByParentId(Long parentId);
'@ @'
    /** 查询子节点数量 */
    public int countChildByParentId(Long parentId);

    /** 查询直接子节点列表（编码级联更新用） */
    public java.util.List<WmsWarehouse> selectChildByParentId(Long parentId);
'@ 'mapper selectChildByParentId'
Save $o

# mapper xml：恢复 selectChildByParentId 查询
$p = Join-Path $repo 'ruoyi-wms\src\main\resources\mapper\wms\WmsWarehouseMapper.xml'
$o = Load $p
Rep $o @'
    <select id="countChildByParentId" parameterType="Long" resultType="int">
'@ @'
    <!-- 查询直接子节点列表（编码级联更新用） -->
    <select id="selectChildByParentId" parameterType="Long" resultMap="WmsWarehouseResult">
        <include refid="selectWarehouseVo"/>
        WHERE w.del_flag = '0' AND w.parent_id = #{parentId}
        ORDER BY w.warehouse_id ASC
    </select>

    <select id="countChildByParentId" parameterType="Long" resultType="int">
'@ 'xml selectChildByParentId'
Save $o
Write-Output 'CFSP WMS PATCH OK'
