package com.ruoyi.mk.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.mk.domain.MkContract;
import com.ruoyi.mk.domain.MkContractChangeLog;
import com.ruoyi.mk.service.IMkContractService;
import com.ruoyi.mk.service.IMkContractChangeService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 合同 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/contract")
public class MkContractController extends BaseController
{
    @Autowired
    private IMkContractService mkContractService;

    @Autowired
    private IMkContractChangeService mkContractChangeService;

    @PreAuthorize("@ss.hasPermi('marketing:contract:list')")
    @GetMapping("/list")
    public TableDataInfo list(MkContract contract)
    {
        startPage();
        List<MkContract> list = mkContractService.selectContractList(contract);
        return getDataTable(list);
    }

    @Log(title = "合同管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('marketing:contract:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MkContract contract)
    {
        List<MkContract> list = mkContractService.selectContractList(contract);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, contract);
        ExcelUtil<MkContract> util = new ExcelUtil<>(MkContract.class);
        util.exportExcel(response, list, "合同数据");
    }

    @PreAuthorize("@ss.hasPermi('marketing:contract:query')")
    @GetMapping(value = "/{contractId}")
    public AjaxResult getInfo(@PathVariable("contractId") Long contractId)
    {
        return AjaxResult.success(mkContractService.selectContractById(contractId));
    }

    @Log(title = "合同管理", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:contract:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody MkContract contract)
    {
        int rows = mkContractService.insertContract(contract);
        // 返回新合同ID，供表单底部「提交」按钮保存后直接提交审批
        return rows > 0 ? AjaxResult.success(contract.getContractId()) : AjaxResult.error("新增合同失败");
    }

    @Log(title = "合同管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:contract:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody MkContract contract)
    {
        return toAjax(mkContractService.updateContract(contract));
    }

    @Log(title = "合同管理", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('marketing:contract:remove')")
    @DeleteMapping("/{contractIds}")
    public AjaxResult remove(@PathVariable Long[] contractIds)
    {
        return toAjax(mkContractService.deleteContractByIds(contractIds));
    }

    /**
     * 提交审批：草稿(0) -> 审批中(1)
     */
    @Log(title = "合同管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:contract:edit')")
    @PutMapping("/submit/{contractId}")
    public AjaxResult submit(@PathVariable("contractId") Long contractId)
    {
        return toAjax(mkContractService.submitApproval(contractId));
    }

    /**
     * 审批通过：审批中(1) -> 已生效(2)
     */
    @Log(title = "合同管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:contract:approve')")
    @PutMapping("/approve/{contractId}")
    public AjaxResult approve(@PathVariable("contractId") Long contractId, @RequestParam(required = false) String approveOpinion)
    {
        return toAjax(mkContractService.approveContract(contractId, approveOpinion));
    }

    /**
     * 审批驳回：审批中(1) -> 草稿(0)
     */
    @Log(title = "合同管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:contract:approve')")
    @PutMapping("/reject/{contractId}")
    public AjaxResult reject(@PathVariable("contractId") Long contractId, @RequestParam(required = false) String approveOpinion)
    {
        return toAjax(mkContractService.rejectContract(contractId, approveOpinion));
    }

    /**
     * 终止合同：已生效(2) -> 已终止(4)
     */
    @Log(title = "合同管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:contract:edit')")
    @PutMapping("/terminate/{contractId}")
    public AjaxResult terminate(@PathVariable("contractId") Long contractId, @RequestParam(required = false) String terminateReason)
    {
        return toAjax(mkContractService.terminateContract(contractId, terminateReason));
    }

    /**
     * 过期恢复：已过期(3) -> 已生效(2)
     */
    @Log(title = "合同管理", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:contract:edit')")
    @PutMapping("/restore/{contractId}")
    public AjaxResult restore(@PathVariable("contractId") Long contractId,
            @RequestParam(required = false) String restoreReason,
            @RequestParam(required = false) String newExpireDate,
            @RequestParam(required = false) Boolean longTerm)
    {
        java.util.Date expire = null;
        if (StringUtils.isNotEmpty(newExpireDate))
        {
            try
            {
                expire = new java.text.SimpleDateFormat("yyyy-MM-dd").parse(newExpireDate);
            }
            catch (java.text.ParseException e)
            {
                return AjaxResult.error("到期日期格式不正确，应为 yyyy-MM-dd");
            }
        }
        return toAjax(mkContractService.restoreExpiredContract(contractId, restoreReason, expire, longTerm));
    }

    /**
     * 合同续签
     */
    @Log(title = "合同管理", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:contract:renew')")
    @PostMapping("/renew/{contractId}")
    public AjaxResult renew(@PathVariable("contractId") Long contractId,
                           @RequestBody com.ruoyi.mk.domain.dto.ContractRenewDTO renewDTO)
    {
        return toAjax(mkContractService.renewContract(contractId, renewDTO));
    }

    /**
     * 查询即将到期的合同
     */
    @PreAuthorize("@ss.hasPermi('marketing:contract:list')")
    @GetMapping("/expiring/{days}")
    public AjaxResult expiring(@PathVariable("days") int days)
    {
        return AjaxResult.success(mkContractService.selectExpiringContracts(days));
    }

    /**
     * 提交合同变更申请
     */
    @Log(title = "合同变更", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:contract:change')")
    @PostMapping("/change")
    public AjaxResult submitChange(@RequestBody MkContractChangeLog changeLog)
    {
        return toAjax(mkContractService.submitContractChange(changeLog));
    }

    /**
     * 提交合同变更申请（批量）
     */
    @Log(title = "合同变更", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('marketing:contract:change')")
    @PostMapping("/change/batch")
    public AjaxResult submitChangeBatch(@RequestBody List<MkContractChangeLog> changeLogs)
    {
        return toAjax(mkContractService.submitContractChanges(changeLogs));
    }

    /**
     * 查询合同变更记录
     */
    @PreAuthorize("@ss.hasPermi('marketing:contract:list')")
    @GetMapping("/change/list/{contractId}")
    public AjaxResult changeLogs(@PathVariable("contractId") Long contractId)
    {
        return AjaxResult.success(mkContractService.selectContractChangeLogs(contractId));
    }

    /**
     * 审批合同变更（按合同ID批量审批）
     */
    @Log(title = "合同变更", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('marketing:contract:change')")
    @PutMapping("/change/approve/contract/{contractId}/{approved}")
    public AjaxResult approveChangeByContract(@PathVariable("contractId") Long contractId,
                                              @PathVariable("approved") boolean approved,
                                              @RequestParam(required = false) String opinion)
    {
        return toAjax(mkContractChangeService.approveChangesByContractId(contractId, approved, opinion));
    }
}
