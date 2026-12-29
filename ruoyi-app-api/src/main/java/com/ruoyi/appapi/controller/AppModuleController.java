package com.ruoyi.appapi.controller;

import java.util.ArrayList;
import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONException;
import com.alibaba.fastjson2.JSONObject;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.system.service.ISysConfigService;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * 移动端模块清单下发
 *
 * 模块清单存于 sys_config（参数键 app.mobile.modules），JSON 数组格式：
 * [{"key":"dms","name":"设备管理","icon":"dms","enabled":true}, ...]
 * 仅返回 enabled=true 的模块，前端据此渲染首页入口；
 * 客户差异（启用哪些模块）由各客户部署库的参数配置决定，移动端包不变。
 */
@RestController
@RequestMapping("/app-api/module")
public class AppModuleController
{
    private static final Logger log = LoggerFactory.getLogger(AppModuleController.class);

    /** 移动端模块清单参数键（sys_config.config_key） */
    public static final String CONFIG_KEY_MODULES = "app.mobile.modules";

    @Autowired
    private ISysConfigService configService;

    /**
     * 获取当前客户启用的移动端模块清单（需登录，移动端用户均可访问）
     */
    @GetMapping("/list")
    public AjaxResult list()
    {
        String value = configService.selectConfigByKey(CONFIG_KEY_MODULES);
        List<JSONObject> modules = parseModules(value);
        return AjaxResult.success(modules);
    }

    /**
     * 解析模块清单 JSON；空配置或格式错误返回空清单（不阻塞移动端使用），
     * 并保留原始报错信息便于排查参数配置问题。
     */
    private List<JSONObject> parseModules(String value)
    {
        List<JSONObject> result = new ArrayList<>();
        if (value == null || value.trim().isEmpty())
        {
            return result;
        }
        try
        {
            JSONArray array = JSON.parseArray(value);
            if (array == null)
            {
                return result;
            }
            for (int i = 0; i < array.size(); i++)
            {
                JSONObject item = array.getJSONObject(i);
                if (item == null)
                {
                    continue;
                }
                // 只下发启用中的模块；缺 enabled 字段视为启用
                Boolean enabled = item.getBoolean("enabled");
                if (enabled == null || enabled)
                {
                    result.add(item);
                }
            }
        }
        catch (JSONException e)
        {
            log.warn("参数 {} 不是合法 JSON 数组，已按空清单处理：{}", CONFIG_KEY_MODULES, e.getMessage());
        }
        return result;
    }
}
