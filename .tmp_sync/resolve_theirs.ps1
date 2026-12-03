param(
    [Parameter(Mandatory=$true)][string]$Repo,
    [Parameter(Mandatory=$true)][string]$ConflictFile
)
$ErrorActionPreference = 'Stop'
$files = Get-Content -Path $ConflictFile -Encoding utf8
$count = 0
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
        '<<<<<<< ours\r?\n.*?=======\r?\n(.*?)>>>>>>> theirs\r?\n',
        ([System.Text.RegularExpressions.RegexOptions]::Singleline))
    $new = $rx.Replace($text, '$1')
    if ($new -ne $text) { $count++ }
    [System.IO.File]::WriteAllText($p, $new, $enc)
}
Write-Output "TAKE-THEIRS filesChanged=$count"
