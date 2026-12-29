package com.ruoyi.appapi.controller;

import java.util.LinkedHashMap;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.system.service.ISysConfigService;

/**
 * 移动端 App 版本检查
 *
 * 版本参数存于 sys_config（app.mobile.*），由 PC 端「系统管理 → 参数设置」维护：
 * - app.mobile.version.latest  最新版本号（如 1.2.0）
 * - app.mobile.version.force   是否强制更新（true/false）
 * - app.mobile.version.url     安装包下载地址
 * - app.mobile.version.note    更新说明（可选）
 *
 * 客户端比对自身版本号与 latest，force=true 时阻断使用直到升级。
 */
@RestController
@RequestMapping("/app-api/version")
public class AppVersionController
{
    public static final String CONFIG_KEY_VERSION_LATEST = "app.mobile.version.latest";
    public static final String CONFIG_KEY_VERSION_FORCE = "app.mobile.version.force";
    public static final String CONFIG_KEY_VERSION_URL = "app.mobile.version.url";
    public static final String CONFIG_KEY_VERSION_NOTE = "app.mobile.version.note";

    @Autowired
    private ISysConfigService configService;

    /**
     * 获取最新版本信息（需登录）；未配置时返回空值，客户端视为无需更新
     */
    @GetMapping("/latest")
    public AjaxResult latest()
    {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("version", configService.selectConfigByKey(CONFIG_KEY_VERSION_LATEST));
        data.put("force", "true".equalsIgnoreCase(configService.selectConfigByKey(CONFIG_KEY_VERSION_FORCE)));
        data.put("url", configService.selectConfigByKey(CONFIG_KEY_VERSION_URL));
        data.put("note", configService.selectConfigByKey(CONFIG_KEY_VERSION_NOTE));
        return AjaxResult.success(data);
    }
}
