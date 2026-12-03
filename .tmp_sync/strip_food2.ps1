param([Parameter(Mandatory=$true)][string]$Repo)
$ErrorActionPreference = 'Stop'

function Load([string]$p) {
    $b = [System.IO.File]::ReadAllBytes($p)
    $hasBom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    $enc = New-Object System.Text.UTF8Encoding($hasBom)
    @{ P = $p; T = $enc.GetString($b); E = $enc }
}
function Save($o) { [System.IO.File]::WriteAllText($o.P, $o.T, $o.E) }

function StripFood([string]$p) {
    $o = Load $p
    $lines = $o.T -split "`r?`n"
    $out = New-Object System.Collections.Generic.List[string]
    $skipUntilBalanced = $false
    $depth = 0
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ($skipUntilBalanced) {
            $depth += ([regex]::Matches($line, '\(')).Count - ([regex]::Matches($line, '\)')).Count
            if ($depth -le 0) { $skipUntilBalanced = $false }
            continue
        }
        if ($line -match '^\s*import\s+com\.ruoyi\.food\.') { continue }
        if ($line -match '批次库存双写同步') { continue }
        if ($line -match '^\s*@Autowired\s*$') {
            $j = $i + 1
            while ($j -lt $lines.Count -and [string]::IsNullOrWhiteSpace($lines[$j])) { $j++ }
            if ($j -lt $lines.Count -and $lines[$j] -match '^\s*private\s+(IFood\w*|Food\w*)\s+\w+\s*;') { continue }
        }
        if ($line -match '^\s*private\s+(IFood\w*|Food\w*)\s+\w+\s*;') { continue }
        if ($line -match 'foodBatchStockService\.|foodBatchService\.') {
            $depth = ([regex]::Matches($line, '\(')).Count - ([regex]::Matches($line, '\)')).Count
            if ($depth -le 0 -and $line.TrimEnd().EndsWith(';')) { continue }
            $skipUntilBalanced = $true
            continue
        }
        $out.Add($line)
    }
    $o.T = ($out -join "`r`n")
    Save $o
}

StripFood (Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInventoryServiceImpl.java')
StripFood (Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsInboundOrderServiceImpl.java')
$p = Join-Path $Repo 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsOutboundOrderServiceImpl.java'
StripFood $p

$o = Load $p
if ($o.T -notmatch 'private void validateDetailsBatchShippable') {
    $stub = "    private void validateDetailsBatchShippable(WmsOutboundOrder order)`r`n    {`r`n        // 本仓库无食品批次(FEFO)管理，跳过批次可发性校验`r`n    }`r`n`r`n    private void allocateBatchIfNeeded(WmsOutboundOrder order, WmsOutboundOrderDetail d,`r`n                                       List<WmsOutboundOrderDetail> allDetails, String username)`r`n    {`r`n        // 本仓库无食品批次(FEFO)管理，不做批次自动分配`r`n    }`r`n"
    $idx = $o.T.LastIndexOf("`r`n}")
    if ($idx -lt 0) { throw "class end not found" }
    $o.T = $o.T.Substring(0, $idx + 2) + $stub + "`r`n}" 
    Save $o
}
Write-Output "STRIP OK: $Repo"
