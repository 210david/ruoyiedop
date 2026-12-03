$pairs = @(
  @('ruoyi-flowable\src\main\java\com\ruoyi\flowable\controller\FlowLedgerController.java'),
  @('ruoyi-flowable\src\main\java\com\ruoyi\flowable\domain\FlowLedger.java'),
  @('ruoyi-flowable\src\main\java\com\ruoyi\flowable\domain\FlowLedgerGrant.java'),
  @('ruoyi-flowable\src\main\java\com\ruoyi\flowable\mapper\FlowLedgerMapper.java'),
  @('ruoyi-flowable\src\main\java\com\ruoyi\flowable\service\impl\FlowLedgerServiceImpl.java'),
  @('ruoyi-flowable\src\main\java\com\ruoyi\flowable\service\IFlowLedgerService.java'),
  @('ruoyi-flowable\src\main\resources\mapper\flowable\FlowLedgerMapper.xml'),
  @('ruoyi-ui\src\api\flowable\ledger.js'),
  @('sql\flow_ledger_menu_20261118.sql'),
  @('sql\oa_ledger.sql'),
  @('sql\upgrade_20261118_flow_ledger.sql')
)
$md5 = [System.Security.Cryptography.MD5]::Create()
foreach ($p in $pairs) {
    $a = "D:\EDOP_QY\EDOP_YHNY\" + $p[0]
    $b = "D:\EDOP_QY\EDOP_YDDF\" + $p[0]
    $ha = '-'
    $hb = '-'
    if (Test-Path $a) { $fa = [System.IO.File]::ReadAllBytes($a); $ha = [System.BitConverter]::ToString($md5.ComputeHash($fa)).Replace('-',''); $sa = $fa.Length } else { $sa = 'MISSING' }
    if (Test-Path $b) { $fb = [System.IO.File]::ReadAllBytes($b); $hb = [System.BitConverter]::ToString($md5.ComputeHash($fb)).Replace('-',''); $sb = $fb.Length } else { $sb = 'MISSING' }
    $eq = if ($ha -eq $hb) { 'SAME' } else { 'DIFF' }
    Write-Output ("$eq  YHNY=$sa B  YDDF=$sb B  " + $p[0])
}
