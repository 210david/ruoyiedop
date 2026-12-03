$ErrorActionPreference = 'Stop'
$p = 'D:\EDOP_QY\EDOP_YDDF\ruoyi-wms\src\main\java\com\ruoyi\wms\mapper\WmsWarehouseMapper.java'
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$nl = "`r`n"
if (-not $t.Contains('selectChildByParentId')) {
  $marker = '    /** 查询子节点数量 */'
  $i = $t.IndexOf($marker)
  if ($i -lt 0) { Write-Host 'WARN'; exit 1 }
  $ins = '    /** 按父节点查询直接子节点（编码级联用） */' + $nl + '    public List<WmsWarehouse> selectChildByParentId(Long parentId);' + $nl + $nl
  $t = $t.Substring(0, $i) + $ins + $t.Substring($i)
  [System.IO.File]::WriteAllText($p, $t, $enc)
  Write-Host 'OK mapper method'
} else { Write-Host 'SKIP' }
