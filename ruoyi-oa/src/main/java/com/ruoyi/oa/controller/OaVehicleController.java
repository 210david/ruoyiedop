package com.ruoyi.oa.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.system.domain.SysConfig;
import com.ruoyi.system.service.ISysConfigService;
import com.ruoyi.oa.domain.OaVehicle;
import com.ruoyi.oa.service.IOaVehicleService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 车辆管理
 */
@RestController
@RequestMapping("/oa/vehicle")
public class OaVehicleController extends BaseController
{
    /** 车辆保险到期提前提醒天数配置键 */
    private static final String INSURANCE_REMIND_DAYS_KEY = "oa.vehicle.insurance.remind.days";

    @Autowired
    private IOaVehicleService oaVehicleService;

    @Autowired
    private ISysConfigService sysConfigService;

    @PreAuthorize("@ss.hasPermi('oa:vehicle:list')")
    @GetMapping("/list")
    public TableDataInfo list(OaVehicle oaVehicle)
    {
        startPage();
        List<OaVehicle> list = oaVehicleService.selectOaVehicleList(oaVehicle);
        return getDataTable(list);
    }

    /**
     * 流程表单浏览框数据源：可用车辆列表（仅需登录，不要求 OA 菜单权限，供公车使用申请等流程弹框选择）
     */
    @GetMapping("/pickerList")
    public TableDataInfo pickerList(OaVehicle oaVehicle)
    {
        // 可用 + 使用中：占用中的车辆仍可被预约到其他时段
        oaVehicle.getParams().put("statusIn", java.util.Arrays.asList("0", "1"));
        startPage();
        List<OaVehicle> list = oaVehicleService.selectOaVehicleList(oaVehicle);
        return getDataTable(list);
    }

    @Log(title = "车辆管理", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('oa:vehicle:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, OaVehicle oaVehicle)
    {
        List<OaVehicle> list = oaVehicleService.selectOaVehicleList(oaVehicle);
        ExcelUtil<OaVehicle> util = new ExcelUtil<>(OaVehicle.class);
        util.exportExcel(response, list, "车辆台账");
    }

    @Log(title = "车辆管理", businessType = BusinessType.IMPORT)
    @PreAuthorize("@ss.hasPermi('oa:vehicle:import')")
    @PostMapping("/importData")
    public AjaxResult importData(MultipartFile file, boolean updateSupport) throws Exception
    {
        ExcelUtil<OaVehicle> util = new ExcelUtil<>(OaVehicle.class);
        List<OaVehicle> vehicleList = util.importExcel(file.getInputStream());
        return oaVehicleService.importVehicle(vehicleList, updateSupport, getUsername());
    }

    @PostMapping("/importTemplate")
    public void importTemplate(HttpServletResponse response)
    {
        ExcelUtil<OaVehicle> util = new ExcelUtil<>(OaVehicle.class);
        util.importTemplateExcel(response, "车辆台账");
    }

    @PreAuthorize("@ss.hasPermi('oa:vehicle:query')")
    @GetMapping(value = "/{vehicleId}")
    public AjaxResult getInfo(@PathVariable("vehicleId") Long vehicleId)
    {
        return AjaxResult.success(oaVehicleService.selectOaVehicleById(vehicleId));
    }

    @PreAuthorize("@ss.hasPermi('oa:vehicle:add')")
    @Log(title = "车辆管理", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody OaVehicle oaVehicle)
    {
        oaVehicle.setCreateBy(getUsername());
        return toAjax(oaVehicleService.insertOaVehicle(oaVehicle));
    }

    @PreAuthorize("@ss.hasPermi('oa:vehicle:edit')")
    @Log(title = "车辆管理", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody OaVehicle oaVehicle)
    {
        oaVehicle.setUpdateBy(getUsername());
        return toAjax(oaVehicleService.updateOaVehicle(oaVehicle));
    }

    @PreAuthorize("@ss.hasPermi('oa:vehicle:remove')")
    @Log(title = "车辆管理", businessType = BusinessType.DELETE)
    @DeleteMapping("/{vehicleIds}")
    public AjaxResult remove(@PathVariable Long[] vehicleIds)
    {
        return toAjax(oaVehicleService.deleteOaVehicleByIds(vehicleIds));
    }

    /**
     * 获取车辆保险到期提醒周期配置（车辆管理列表页「提醒配置」）
     */
    @PreAuthorize("@ss.hasPermi('oa:vehicle:edit')")
    @GetMapping("/remindConfig")
    public AjaxResult getRemindConfig()
    {
        int days = parseRemindDays(sysConfigService.selectConfigByKey(INSURANCE_REMIND_DAYS_KEY));
        AjaxResult result = AjaxResult.success();
        result.put("remindDays", days);
        return result;
    }

    /**
     * 保存车辆保险到期提醒周期配置（车辆管理列表页「提醒配置」）
     */
    @PreAuthorize("@ss.hasPermi('oa:vehicle:edit')")
    @Log(title = "车辆保险到期提醒配置", businessType = BusinessType.UPDATE)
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
        query.setConfigKey(INSURANCE_REMIND_DAYS_KEY);
        List<SysConfig> list = sysConfigService.selectConfigList(query);
        if (list == null || list.isEmpty())
        {
            SysConfig config = new SysConfig();
            config.setConfigName("车辆保险到期提前提醒天数");
            config.setConfigKey(INSURANCE_REMIND_DAYS_KEY);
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
