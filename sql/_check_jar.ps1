Add-Type -AssemblyName System.IO.Compression.FileSystem
# Auto-detect newest runnable jar (name follows pom.xml finalName, so don't hardcode it)
$targetDir = Join-Path $PSScriptRoot '..\ruoyi-admin\target'
$jar = Get-ChildItem -Path $targetDir -Filter '*.jar' -File |
       Where-Object { $_.Name -notlike '*.original' } |
       Sort-Object LastWriteTime -Descending |
       Select-Object -First 1
if (-not $jar) { Write-Error "No runnable jar found in $targetDir"; exit 1 }
$jarPath = $jar.FullName
Write-Host "JAR: $jarPath"
$zip = [System.IO.Compression.ZipFile]::OpenRead($jarPath)
$zip.Entries | Where-Object { $_.Name -like '*MmsDemand*' } | ForEach-Object { Write-Host $_.FullName }
$zip.Dispose()
