package com.ruoyi.wspush.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.socket.server.standard.ServerEndpointExporter;

/**
 * WebSocket 配置：启用 @ServerEndpoint 注解端点
 *
 * 说明：在独立 Servlet 容器（Tomcat）下必须显式注册 ServerEndpointExporter
 *      让 Spring 扫描 @ServerEndpoint 注解并纳入 Spring 容器管理（从而支持注入 Bean）
 */
@Configuration
public class WebSocketConfig
{
    @Bean
    public ServerEndpointExporter serverEndpointExporter()
    {
        return new ServerEndpointExporter();
    }
}
