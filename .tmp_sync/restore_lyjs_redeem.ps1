$ErrorActionPreference = 'Stop'
$root = 'D:\EDOP_QY\EDOP_LYJS'
$enc = New-Object System.Text.UTF8Encoding($false)
function Read-U8([string]$p) { return [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8) }
function Insert-BeforeLastBrace([string]$path, [string]$snippet) {
  $t = Read-U8 $path
  if ($t.Contains('redeem(') -and $path.EndsWith('.java') -and $t.Contains($snippet.Trim().Split("`n")[0].Trim())) { Write-Host "SKIP $path"; return }
  $i = $t.LastIndexOf('}')
  if ($i -lt 0) { Write-Host "WARN no brace $path"; return }
  $nl = "`n"
  if ($t.Contains("`r`n")) { $nl = "`r`n" }
  $t = $t.Substring(0, $i) + $snippet.Replace("`n", $nl) + $nl + $t.Substring($i)
  [System.IO.File]::WriteAllText($path, $t, $enc)
  Write-Host "OK inserted $path"
}

$ctl = Join-Path $root 'ruoyi-mk\src\main\java\com\ruoyi\mk\controller\MkRebateController.java'
$ctlSnippet = @'

    /** 返利兑现 */
    @Log(title = "返利兑现", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:rebate:redeem')")
    @PutMapping("/redeem/{settleId}")
    public AjaxResult redeem(@PathVariable Long settleId, @RequestParam String redeemType)
    {
        return toAjax(mkRebateService.redeem(settleId, redeemType));
    }
'@
if ((Read-U8 $ctl).Contains('redeem(')) { Write-Host 'SKIP controller' } else { Insert-BeforeLastBrace $ctl $ctlSnippet }

$svc = Join-Path $root 'ruoyi-mk\src\main\java\com\ruoyi\mk\service\IMkRebateService.java'
$svcSnippet = @'

    /** 返利兑现 */
    public int redeem(Long settleId, String redeemType);
'@
if ((Read-U8 $svc).Contains('redeem(')) { Write-Host 'SKIP interface' } else { Insert-BeforeLastBrace $svc $svcSnippet }

$impl = Join-Path $root 'ruoyi-mk\src\main\java\com\ruoyi\mk\service\impl\MkRebateServiceImpl.java'
$implSnippet = @'

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int redeem(Long settleId, String redeemType)
    {
        MkRebateSettle settle = mkRebatePolicyMapper.selectSettleById(settleId);
        if (settle == null)
        {
            throw new ServiceException("返利结算单不存在");
        }
        if (!"0".equals(settle.getStatus()))
        {
            throw new ServiceException("只有待兑现状态的结算单才能兑现");
        }
        if (StringUtils.isEmpty(redeemType))
        {
            throw new ServiceException("兑现方式不能为空");
        }
        MkRebateSettle update = new MkRebateSettle();
        update.setSettleId(settleId);
        update.setStatus("1");
        update.setRedeemType(redeemType);
        update.setRedeemDate(new Date());
        update.setRedeemBy(SecurityUtils.getUsername());
        update.setUpdateBy(SecurityUtils.getUsername());
        return mkRebatePolicyMapper.updateSettle(update);
    }
'@
if ((Read-U8 $impl).Contains('public int redeem(')) { Write-Host 'SKIP impl' } else { Insert-BeforeLastBrace $impl $implSnippet }

$api = Join-Path $root 'ruoyi-ui\src\api\mk\rebate.js'
$at = Read-U8 $api
if (-not $at.Contains('redeemSettle')) {
  $add = "`n// 返利兑现（待兑现结算单标记兑现方式）`nexport function redeemSettle(settleId, redeemType) {`n  return request({ url: '/mk/rebate/redeem/' + settleId, method: 'put', params: { redeemType: redeemType } })`n}`n"
  [System.IO.File]::WriteAllText($api, $at + $add, $enc)
  Write-Host 'OK api redeemSettle'
} else { Write-Host 'SKIP api' }
Write-Host 'DONE'
