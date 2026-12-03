$f = 'D:\EDOP_QY\EDOP_LYJS\ruoyi-ui\src\layout\components\Sidebar\SidebarItem.vue'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$content = [System.IO.File]::ReadAllText($f, $utf8)
$newBlock = [System.IO.File]::ReadAllText('D:\EDOP_QY\EDOP_YDDF\.tmp_start\sidebar_block_new.txt', $utf8)
$newBlock = $newBlock.TrimEnd("`r", "`n") -replace "`n", "`r`n"
$pattern = '(?s)  if \(routeQuery\) \{.*?\r\n  \}\r\n  return fullPath'
if ([regex]::IsMatch($content, $pattern)) {
    $content = [regex]::Replace($content, $pattern, $newBlock + "`r`n  return fullPath")
    [System.IO.File]::WriteAllText($f, $content, $utf8)
    Write-Output 'PATCHED'
} else {
    Write-Output 'PATTERN NOT FOUND'
}
