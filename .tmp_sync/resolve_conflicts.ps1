param(
    [Parameter(Mandatory=$true)][string]$Repo,
    [Parameter(Mandatory=$true)][string]$ConflictFile,
    [Parameter(Mandatory=$true)][string]$OutDir
)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$remaining = @()
$resolved = 0
$files = Get-Content -Path $ConflictFile -Encoding utf8
foreach ($entry in $files) {
    if ([string]::IsNullOrWhiteSpace($entry)) { continue }
    $rel = ($entry -split ' :: ')[0].Trim()
    $p = Join-Path $Repo ($rel -replace '/', '\')
    if (-not (Test-Path $p)) { continue }
    $bytes = [System.IO.File]::ReadAllBytes($p)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    $enc = New-Object System.Text.UTF8Encoding($hasBom)
    $text = $enc.GetString($bytes)
    $rx = New-Object System.Text.RegularExpressions.Regex(
        '<<<<<<< ours\r?\n(.*?)=======\r?\n(.*?)>>>>>>> theirs\r?\n',
        ([System.Text.RegularExpressions.RegexOptions]::Singleline))
    $left = 0
    $result = $rx.Replace($text, {
        param($m)
        $ours = $m.Groups[1].Value
        $theirs = $m.Groups[2].Value
        if (($ours -replace '\s','') -eq ($theirs -replace '\s','')) {
            return $theirs
        } else {
            $script:left++
            return $m.Value
        }
    })
    [System.IO.File]::WriteAllText($p, $result, $enc)
    $resolved++
    if ($left -gt 0) { $remaining += "$rel :: $left" }
}
$remaining | Set-Content (Join-Path $OutDir 'remaining.txt') -Encoding utf8
Write-Output "RESOLVE files=$resolved remainingFiles=$($remaining.Count)"
