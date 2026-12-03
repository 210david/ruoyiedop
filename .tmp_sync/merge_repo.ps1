param(
    [Parameter(Mandatory=$true)][string]$Repo,
    [Parameter(Mandatory=$true)][string]$Base,
    [Parameter(Mandatory=$true)][string]$Dwx,
    [Parameter(Mandatory=$true)][string]$OutDir
)
$ErrorActionPreference = 'Stop'

$paths = @(
 'ruoyi-wms/src/main','ruoyi-mk/src/main','ruoyi-pms/src/main',
 'ruoyi-ui/src/views/wms','ruoyi-ui/src/views/mk','ruoyi-ui/src/views/pms',
 'ruoyi-ui/src/api/wms','ruoyi-ui/src/api/mk','ruoyi-ui/src/api/pms')

function GitOut([string]$dir, [string]$argLine) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'git'
    $psi.Arguments = $argLine
    $psi.WorkingDirectory = $dir
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $out = $p.StandardOutput.ReadToEnd()
    $err = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    return @{ Code = $p.ExitCode; Out = $out; Err = $err }
}
function GitBytes([string]$dir, [string]$sha) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'git'
    $psi.Arguments = "cat-file blob $sha"
    $psi.WorkingDirectory = $dir
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $ms = New-Object System.IO.MemoryStream
    $p.StandardOutput.BaseStream.CopyTo($ms)
    $p.WaitForExit()
    return $ms.ToArray()
}
function Resolve-Blob([string]$dir, [string]$rev) {
    $r = GitOut $dir "rev-parse -q --verify $rev"
    if ($r.Code -ne 0) { return $null }
    return $r.Out.Trim()
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$files = @()
$r = GitOut $Dwx "ls-tree -r HEAD -- $($paths -join ' ')"
foreach ($line in ($r.Out -split "`n")) {
    if ($line -match '^\S+\s+blob\s+([0-9a-f]{40})\s+(.+)$') {
        $files += ,@($matches[1], $matches[2].Trim())
    }
}

$added = 0; $merged = 0; $skipped = 0; $conflicts = @(); $errors = @()
$tmp = Join-Path $OutDir 'tmp'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

foreach ($f in $files) {
    $dwxSha = $f[0]; $rel = $f[1]
    $targetPath = Join-Path $Repo ($rel -replace '/', '\')
    $targetSha = Resolve-Blob $Repo "HEAD`:$rel"
    if ($null -eq $targetSha) {
        $bytes = GitBytes $Dwx $dwxSha
        $dir = Split-Path $targetPath -Parent
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        [System.IO.File]::WriteAllBytes($targetPath, $bytes)
        $added++
        continue
    }
    if ($targetSha -eq $dwxSha) { $skipped++; continue }

    $bytes = GitBytes $Dwx $dwxSha
    $isBinary = $false
    foreach ($b in $bytes) { if ($b -eq 0) { $isBinary = $true; break } }
    if ($isBinary) {
        $dir = Split-Path $targetPath -Parent
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        [System.IO.File]::WriteAllBytes($targetPath, $bytes)
        $merged++
        continue
    }

    $baseSha = Resolve-Blob $Dwx "$Base`:$rel"
    $oursPath = Join-Path $tmp 'ours'
    $basePath = Join-Path $tmp 'base'
    $theirsPath = Join-Path $tmp 'theirs'
    [System.IO.File]::WriteAllBytes($oursPath, (GitBytes $Repo $targetSha))
    if ($null -ne $baseSha) { [System.IO.File]::WriteAllBytes($basePath, (GitBytes $Dwx $baseSha)) } else { [System.IO.File]::WriteAllBytes($basePath, [byte[]]@()) }
    [System.IO.File]::WriteAllBytes($theirsPath, $bytes)

    $m = GitOut $tmp "merge-file -L ours -L base -L theirs `"$oursPath`" `"$basePath`" `"$theirsPath`""
    if ($m.Code -ge 0 -and $m.Code -lt 128) {
        $dir = Split-Path $targetPath -Parent
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        Copy-Item $oursPath $targetPath -Force
        $merged++
        if ($m.Code -gt 0) { $conflicts += "$rel :: $($m.Code)" }
    } else {
        $errors += "$rel :: code=$($m.Code) $($m.Err)"
    }
}
Remove-Item $tmp -Recurse -Force

$conflicts | Set-Content (Join-Path $OutDir 'conflicts.txt') -Encoding utf8
$errors | Set-Content (Join-Path $OutDir 'errors.txt') -Encoding utf8
Write-Output "REPO=$Repo added=$added merged=$merged skipped=$skipped conflicts=$($conflicts.Count) errors=$($errors.Count)"
