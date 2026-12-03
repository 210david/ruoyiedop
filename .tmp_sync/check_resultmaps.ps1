$ErrorActionPreference = 'Stop'
$repos = @('D:\EDOP_QY\EDOP_CFSP\EDOP_CFSP_KF','D:\EDOP_QY\EDOP_YDDF','D:\EDOP_QY\EDOP_LYJS','D:\EDOP_QY\EDOP_YHNY','D:\EDOP_QY\EDOP_YLSP','E:\AIcode\EDOP\RuoYi\RuoYi-Vue3')
$skip = @('params','createBy','createTime','updateBy','updateTime','remark','searchValue','beginTime','endTime')
foreach ($repo in $repos) {
  Write-Host "=== $repo ==="
  $allJava = Get-ChildItem -Path $repo -Recurse -Filter *.java -File -ErrorAction SilentlyContinue
  $byLeaf = @{}
  foreach ($j in $allJava) { $byLeaf[$j.BaseName] = $j.FullName }
  $xmls = Get-ChildItem -Path (Join-Path $repo 'ruoyi-wms\src\main\resources'),(Join-Path $repo 'ruoyi-mk\src\main\resources'),(Join-Path $repo 'ruoyi-pms\src\main\resources') -Recurse -Filter *.xml -ErrorAction SilentlyContinue
  foreach ($x in $xmls) {
    $txt = [System.IO.File]::ReadAllText($x.FullName, [System.Text.Encoding]::UTF8)
    $rmMatches = [regex]::Matches($txt, '<resultMap\s+type="([^"]+)"[^>]*>(.*?)</resultMap>', 'Singleline')
    foreach ($rm in $rmMatches) {
      $type = $rm.Groups[1].Value
      $body = $rm.Groups[2].Value
      $props = [regex]::Matches($body, '<(?:result|id|association|collection)\s+property="([^"]+)"') | ForEach-Object { $_.Groups[1].Value }
      $leaf = ($type -split '\.')[-1]
      if (-not $byLeaf.ContainsKey($leaf)) { Write-Host "  [NO-CLASS] $type ($($x.Name))"; continue }
      $jt = [System.IO.File]::ReadAllText($byLeaf[$leaf], [System.Text.Encoding]::UTF8)
      foreach ($p in ($props | Sort-Object -Unique)) {
        if ($skip -contains $p) { continue }
        if ($jt -notmatch ("private\s+[^\r\n;]+\s" + [regex]::Escape($p) + "\s*;")) {
          Write-Host "  [MISSING-PROP] $type.$p  <- $($x.Name)"
        }
      }
    }
  }
}
Write-Host 'DONE'
