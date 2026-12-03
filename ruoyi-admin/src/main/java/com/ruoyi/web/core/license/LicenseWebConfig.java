package com.ruoyi.web.core.license;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * 授权拦截器注册
 *
 * @author ruoyi
 */
@Configuration
public class LicenseWebConfig implements WebMvcConfigurer
{
    @Autowired
    private LicenseCheckInterceptor licenseCheckInterceptor;

    @Override
    public void addInterceptors(InterceptorRegistry registry)
    {
        registry.addInterceptor(licenseCheckInterceptor).addPathPatterns("/**");
    }
}
