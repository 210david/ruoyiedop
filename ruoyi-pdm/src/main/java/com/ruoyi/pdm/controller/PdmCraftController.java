package com.ruoyi.pdm.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.pdm.domain.PdmCraft;
import com.ruoyi.pdm.service.IPdmCraftService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 工艺档案 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/pdm/craft")
public class PdmCraftController extends BaseController
{
    @Autowired
    private IPdmCraftService craftService;

    /**
     * 查询工艺档案列表（分页）
     */
    @PreAuthorize("@ss.hasPermi('pdm:craft:list')")
    @GetMapping("/list")
    public TableDataInfo list(PdmCraft craft)
    {
        startPage();
        List<PdmCraft> list = craftService.selectCraftList(craft);
        return getDataTable(list);
    }

    /**
     * 导出工艺档案
     */
    @Log(title = "工艺档案", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('pdm:craft:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, PdmCraft craft)
    {
        List<PdmCraft> list = craftService.selectCraftList(craft);
        ExcelUtil<PdmCraft> util = new ExcelUtil<>(PdmCraft.class);
        util.exportExcel(response, list, "工艺档案数据");
    }

    /**
     * 获取工艺档案详情（含加工参数与操作规范明细）
     */
    @PreAuthorize("@ss.hasPermi('pdm:craft:query')")
    @GetMapping(value = "/{craftId}")
    public AjaxResult getInfo(@PathVariable("craftId") Long craftId)
    {
        return success(craftService.selectCraftById(craftId));
    }

    /**
     * 按产品编码查询生效工艺（工单引用入口：生产模块按产品编码获取最新生效版工艺）
     */
    @PreAuthorize("@ss.hasPermi('pdm:craft:query')")
    @GetMapping(value = "/effective/{productCode}")
    public AjaxResult effectiveByProduct(@PathVariable("productCode") String productCode)
    {
        return success(craftService.selectEffectiveCraftByProductCode(productCode));
    }

    /**
     * 新增工艺档案
     */
    @Log(title = "工艺档案", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('pdm:craft:add')")
    @PostMapping
    public AjaxResult add(@RequestBody PdmCraft craft)
    {
        return toAjax(craftService.insertCraft(craft));
    }

    /**
     * 修改工艺档案（已发布工艺修订自动升版）
     */
    @Log(title = "工艺档案", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pdm:craft:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody PdmCraft craft)
    {
        return toAjax(craftService.updateCraft(craft));
    }

    /**
     * 工艺发布（版本生效，车间/工单可引用）
     */
    @Log(title = "工艺发布", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pdm:craft:publish')")
    @PutMapping("/publish/{craftId}")
    public AjaxResult publish(@PathVariable("craftId") Long craftId, @RequestBody(required = false) PdmCraft params)
    {
        String remark = params != null ? params.getPublishRemark() : null;
        return toAjax(craftService.publishCraft(craftId, remark));
    }

    /**
     * 停用工艺（生命周期终止动作，不走变更单）
     */
    @Log(title = "工艺停用", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pdm:craft:disable')")
    @PutMapping("/disable/{craftId}")
    public AjaxResult disable(@PathVariable("craftId") Long craftId, @RequestBody(required = false) PdmCraft params)
    {
        String remark = params != null ? params.getRemark() : null;
        return toAjax(craftService.disableCraft(craftId, remark));
    }

    /**
     * 恢复工艺（已停用 → 已发布）
     */
    @Log(title = "工艺恢复", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pdm:craft:enable')")
    @PutMapping("/enable/{craftId}")
    public AjaxResult enable(@PathVariable("craftId") Long craftId)
    {
        return toAjax(craftService.enableCraft(craftId));
    }

    /**
     * 删除工艺档案（软删除）
     */
    @Log(title = "工艺档案", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('pdm:craft:remove')")
    @DeleteMapping("/{craftIds}")
    public AjaxResult remove(@PathVariable Long[] craftIds)
    {
        return toAjax(craftService.deleteCraftByIds(craftIds));
    }

    /**
     * 历史工艺文档批量导入（方案 3.5）：
     * 批量录入工艺档案基本信息（产品编码+名称+类型+附件地址），逐行校验并落库；
     * 与批量导入模板配合使用，导入成功返回成功/失败统计与失败原因。
     */
    @Log(title = "工艺档案", businessType = BusinessType.IMPORT)
    @PreAuthorize("@ss.hasPermi('pdm:craft:import')")
    @PostMapping("/importData")
    public AjaxResult importData(@RequestBody List<PdmCraft> craftList)
    {
        return success(craftService.importCrafts(craftList));
    }
}
