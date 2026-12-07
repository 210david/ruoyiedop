package com.ruoyi.safety.controller;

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
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.system.domain.SysConfig;
import com.ruoyi.system.service.ISysConfigService;
import com.ruoyi.safety.domain.SafetyCert;
import com.ruoyi.safety.service.ISafetyCertService;
import jakarta.servlet.http.HttpServletResponse;

@RestController
@RequestMapping("/safety/cert")
public class SafetyCertController extends BaseController
{
    /** 证照到期提前提醒天数配置键 */
    private static final String REMIND_DAYS_KEY = "safety.cert.remind.days";

    @Autowired
    private ISafetyCertService safetyCertService;

    @Autowired
    private ISysConfigService sysConfigService;

    @PreAuthorize("@ss.hasPermi('safety:cert:list')")
    @GetMapping("/list")
    public TableDataInfo list(SafetyCert cert)
    {
        startPage();
        List<SafetyCert> list = safetyCertService.selectSafetyCertList(cert);
        return getDataTable(list);
    }

    @Log(title = "安全证照", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('safety:cert:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, SafetyCert cert)
    {
        List<SafetyCert> list = safetyCertService.selectSafetyCertList(cert);
        list = com.ruoyi.common.utils.ExportIdFilter.filter(list, cert);
        ExcelUtil<SafetyCert> util = new ExcelUtil<>(SafetyCert.class);
        util.exportExcel(response, list, "安全证照");
    }

    @PreAuthorize("@ss.hasPermi('safety:cert:query')")
    @GetMapping(value = "/{certId}")
    public AjaxResult getInfo(@PathVariable("certId") Long certId)
    {
        return AjaxResult.success(safetyCertService.selectSafetyCertById(certId));
    }

    @PreAuthorize("@ss.hasPermi('safety:cert:add')")
    @Log(title = "安全证照", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody SafetyCert cert)
    {
        return toAjax(safetyCertService.insertSafetyCert(cert));
    }

    @PreAuthorize("@ss.hasPermi('safety:cert:edit')")
    @Log(title = "安全证照", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody SafetyCert cert)
    {
        return toAjax(safetyCertService.updateSafetyCert(cert));
    }

    @PreAuthorize("@ss.hasPermi('safety:cert:remove')")
    @Log(title = "安全证照", businessType = BusinessType.DELETE)
    @DeleteMapping("/{certIds}")
    public AjaxResult remove(@PathVariable Long[] certIds)
    {
        return toAjax(safetyCertService.deleteSafetyCertByIds(certIds));
    }

    /**
     * 获取到期提醒周期配置（证照管理列表页「提醒配置」）
     */
    @PreAuthorize("@ss.hasPermi('safety:cert:edit')")
    @GetMapping("/remindConfig")
    public AjaxResult getRemindConfig()
    {
        int days = parseRemindDays(sysConfigService.selectConfigByKey(REMIND_DAYS_KEY));
        AjaxResult result = AjaxResult.success();
        result.put("remindDays", days);
        return result;
    }

    /**
     * 保存到期提醒周期配置（证照管理列表页「提醒配置」）
     */
    @PreAuthorize("@ss.hasPermi('safety:cert:edit')")
    @Log(title = "证照到期提醒配置", businessType = BusinessType.UPDATE)
    @PutMapping("/remindConfig")
    public AjaxResult saveRemindConfig(@RequestBody java.util.Map<String, Object> body)
    {
        Object val = body == null ? null : body.get("remindDays");
        if (val == null)
        {
            return error("提醒周期天数不能为空");
        }
        int days;
        try
        {
            days = Integer.parseInt(String.valueOf(val).trim());
        }
        catch (NumberFormatException e)
        {
            return error("提醒周期天数必须为数字");
        }
        if (days < 1 || days > 365)
        {
            return error("提醒周期天数须在 1~365 之间");
        }

        SysConfig query = new SysConfig();
        query.setConfigKey(REMIND_DAYS_KEY);
        java.util.List<SysConfig> list = sysConfigService.selectConfigList(query);
        if (list == null || list.isEmpty())
        {
            SysConfig config = new SysConfig();
            config.setConfigName("证照到期提前提醒天数");
            config.setConfigKey(REMIND_DAYS_KEY);
            config.setConfigValue(String.valueOf(days));
            config.setConfigType("N");
            config.setCreateBy(getUsername());
            sysConfigService.insertConfig(config);
        }
        else
        {
            SysConfig config = list.get(0);
            config.setConfigValue(String.valueOf(days));
            config.setUpdateBy(getUsername());
            sysConfigService.updateConfig(config);
        }
        return success();
    }

    private int parseRemindDays(String val)
    {
        if (StringUtils.isNotEmpty(val))
        {
            try
            {
                int days = Integer.parseInt(val.trim());
                if (days > 0 && days <= 365) return days;
            }
            catch (NumberFormatException ignored) { }
        }
        return 30;
    }
}