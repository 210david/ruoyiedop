package com.ruoyi.web.core.license;

import java.io.IOException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;
import com.alibaba.fastjson2.JSON;
import com.ruoyi.common.core.domain.AjaxResult;

/**
 * 授权强制拦截器：授权已过期 / 签名校验失败 / 数据异常时阻断业务接口，
 * 仅放行登录、注销、验证码、用户信息、路由、授权管理、系统参数等基础接口，
 * 保证管理员仍可登录系统重新导入授权文件。
 *
 * @author ruoyi
 */
@Component
public class LicenseCheckInterceptor implements HandlerInterceptor
{
    /** 授权异常时仍放行的接口（前端登录与授权页必需） */
    private static final String[] WHITELIST = {
        "/login", "/logout", "/register", "/captchaImage",
        "/getInfo", "/getRouters",
        "/system/license/**",
        "/system/config/configKey/**",
        "/websocket/**"
    };

    @Autowired
    private LicenseManager licenseManager;

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) throws IOException
    {
        if (licenseManager.isBusinessAllowed())
        {
            return true;
        }
        String uri = request.getRequestURI();
        String context = request.getContextPath();
        if (StringUtils_hasPrefix(uri, context))
        {
            uri = uri.substring(context.length());
        }
        for (String pattern : WHITELIST)
        {
            if (match(pattern, uri))
            {
                return true;
            }
        }
        response.setStatus(HttpStatus.FORBIDDEN.value());
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.setCharacterEncoding("UTF-8");
        response.getWriter().write(JSON.toJSONString(AjaxResult.error(HttpStatus.FORBIDDEN.value(), licenseManager.blockReason())));
        return false;
    }

    private boolean StringUtils_hasPrefix(String uri, String context)
    {
        return context != null && !context.isEmpty() && uri.startsWith(context);
    }

    /** 简化版 Ant 路径匹配（支持 ** 与 * 通配） */
    private boolean match(String pattern, String path)
    {
        if (pattern.endsWith("/**"))
        {
            return path.startsWith(pattern.substring(0, pattern.length() - 3));
        }
        return pattern.equals(path);
    }
}
