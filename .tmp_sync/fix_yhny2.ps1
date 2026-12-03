$ErrorActionPreference = 'Stop'
$root = 'D:\EDOP_QY\EDOP_YHNY'
$enc = New-Object System.Text.UTF8Encoding($false)
function Read-U8([string]$p) { return [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8) }
function Write-U8([string]$p, [string]$t) { [System.IO.File]::WriteAllText($p, $t, $enc) }
$nl = "`r`n"
$p1 = Join-Path $root 'ruoyi-wms\src\main\java\com\ruoyi\wms\service\impl\WmsMaterialServiceImpl.java'
$t1 = Read-U8 $p1
if (-not $t1.Contains('MATERIAL_TYPE_MAP = new HashMap')) {
  $marker = '    /** 计量单位 文字→数字 映射表 */'
  $i = $t1.IndexOf($marker)
  if ($i -lt 0) { Write-Host 'WARN material marker'; exit 1 }
  $ins = '    /** 物料类型 文字→数字 映射表 */' + $nl +
         '    private static final Map<String, String> MATERIAL_TYPE_MAP = new HashMap<>();' + $nl +
         '    /** 物料类型 数字→文字 映射表（用于导入结果展示） */' + $nl +
         '    private static final Map<String, String> MATERIAL_TYPE_REVERSE = new HashMap<>();' + $nl +
         '    static {' + $nl +
         '        MATERIAL_TYPE_MAP.put("原材料", "0");' + $nl +
         '        MATERIAL_TYPE_MAP.put("半成品", "1");' + $nl +
         '        MATERIAL_TYPE_MAP.put("成品", "2");' + $nl +
         '        MATERIAL_TYPE_MAP.put("辅料", "3");' + $nl +
         '        MATERIAL_TYPE_MAP.put("服务", "4");' + $nl +
         '        MATERIAL_TYPE_MAP.put("工程", "5");' + $nl +
         '        MATERIAL_TYPE_REVERSE.put("0", "原材料");' + $nl +
         '        MATERIAL_TYPE_REVERSE.put("1", "半成品");' + $nl +
         '        MATERIAL_TYPE_REVERSE.put("2", "成品");' + $nl +
         '        MATERIAL_TYPE_REVERSE.put("3", "辅料");' + $nl +
         '        MATERIAL_TYPE_REVERSE.put("4", "服务");' + $nl +
         '        MATERIAL_TYPE_REVERSE.put("5", "工程");' + $nl +
         '    }' + $nl
  $t1 = $t1.Substring(0, $i) + $ins + $t1.Substring($i)
  Write-U8 $p1 $t1
  Write-Host 'OK material constants inserted'
} else { Write-Host 'SKIP material constants' }
