$ErrorActionPreference = 'Stop'
$repo = 'D:\EDOP_QY\EDOP_LYJS'
function Load([string]$p) {
    $b = [System.IO.File]::ReadAllBytes($p)
    $hasBom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    $enc = New-Object System.Text.UTF8Encoding($hasBom)
    @{ P = $p; T = $enc.GetString($b); E = $enc }
}
function Save($o) { [System.IO.File]::WriteAllText($o.P, $o.T, $o.E) }

# 1. 接口去重：删除第二处 selectCustomerListPlain 声明
$p = Join-Path $repo 'ruoyi-mk\src\main\java\com\ruoyi\mk\service\IMkCustomerService.java'
$o = Load $p
$marker = "    /** 查询客户列表（手机号明文，导出接口按权限选用） */`r`n    public List<MkCustomer> selectCustomerListPlain(MkCustomer customer);`r`n`r`n"
if (-not $o.T.Contains($marker)) {
    $marker2 = "    /** 查询客户列表（手机号明文，导出接口按权限选用） */`n    public List<MkCustomer> selectCustomerListPlain(MkCustomer customer);`n`n"
    if ($o.T.Contains($marker2)) { $o.T = $o.T.Replace($marker2, '') } else { throw 'iface dup not found' }
} else { $o.T = $o.T.Replace($marker, '') }
Save $o

# 2. 实现去重：删除第一处（金蝶同步适配）重复实现
$p = Join-Path $repo 'ruoyi-mk\src\main\java\com\ruoyi\mk\service\impl\MkCustomerServiceImpl.java'
$o = Load $p
$body = @'
    /**
     * 查询客户列表（手机号明文，金蝶同步适配用，不走脱敏）
     */
    @Override
    public List<MkCustomer> selectCustomerListPlain(MkCustomer customer)
    {
        return mkCustomerMapper.selectCustomerList(customer);
    }

'@
$eol = if ($o.T.Contains("`r`n")) { "`r`n" } else { "`n" }
$body = ($body -replace "`r`n", "`n") -replace "`n", $eol
if (-not $o.T.Contains($body)) { throw 'impl dup not found' }
$o.T = $o.T.Replace($body, '')
Save $o

# 3. 移除发货控制器中的批次接口（本仓无食品批次）
$p = Join-Path $repo 'ruoyi-mk\src\main\java\com\ruoyi\mk\controller\MkShipmentController.java'
$b = [System.IO.File]::ReadAllBytes($p)
$hasBom = ($b.Length -ge 3 -and $b[0] -eq 0xEF)
$enc = New-Object System.Text.UTF8Encoding($hasBom)
$lines = New-Object System.Collections.Generic.List[string]
($enc.GetString($b) -split "`r?`n") | ForEach-Object { $lines.Add($_) }
$fi = -1
for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match 'private MkShipmentMapper mkShipmentMapper;') { $fi = $i; break } }
if ($fi -ge 0) {
    $start = $fi - 1
    if ($lines[$start].Trim() -eq '@Autowired') { $lines.RemoveAt($fi); $lines.RemoveAt($start) } else { $lines.RemoveAt($fi) }
    if ($start -lt $lines.Count -and [string]::IsNullOrWhiteSpace($lines[$start])) { $lines.RemoveAt($start) }
}
$gi = -1
for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '@GetMapping\("/outboundBatches"\)') { $gi = $i; break } }
if ($gi -ge 0) {
    $up = $gi - 1
    if ($lines[$up].Trim() -match '^@PreAuthorize') { $up-- }
    while ($up -ge 0 -and $lines[$up].Trim() -ne '/**') { $up-- }
    $end = $gi
    while ($end -lt $lines.Count -and $lines[$end].Trim() -ne '}') { $end++ }
    if ($end -lt $lines.Count -and ($end + 1) -lt $lines.Count -and [string]::IsNullOrWhiteSpace($lines[$end + 1])) { $end++ }
    if ($up -ge 0) { for ($k = $end; $k -ge $up; $k--) { $lines.RemoveAt($k) } }
}
[System.IO.File]::WriteAllText($p, ($lines -join "`r`n"), $enc)
Write-Output 'FIX LYJS OK'
