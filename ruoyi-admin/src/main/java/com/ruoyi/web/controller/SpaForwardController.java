package com.ruoyi.web.controller;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.core.io.ClassPathResource;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ResponseBody;

import java.io.IOException;
import java.nio.charset.StandardCharsets;

/**
 * EDOP 桌面端 SPA 路由兜底 + 静态资源 serve
 *
 * 为什么需要这个 Controller?
 *   Spring Boot 4 jar 打包后有两个坑:
 *   1. /desktop/ 这种"目录请求"的 index.html 自动查找不可靠 → 抛异常 → 500 JSON
 *   2. Spring MVC 的 @Controller 会在静态资源处理器之前匹配 /** 通配,
 *      如果 Controller 不处理 assets 文件,它们也会 404
 *
 * 解决方案:
 *   一个 Controller 搞定所有 /desktop/** 请求:
 *   - /desktop, /desktop/          → 返回 index.html (SPA 入口)
 *   - /desktop/任何非 assets 路径    → 返回 index.html (SPA hash 路由接管)
 *   - /desktop/assets/**            → 从 classpath:/static/desktop/assets/ 读文件返回
 *
 * SecurityConfig 已放行 /desktop/**,所有请求允许匿名。
 */
@Controller
public class SpaForwardController {

    private static final String CP_BASE = "static/desktop/";

    /** 缓存 index.html,避免每次从 jar 里读 */
    private static volatile byte[] cachedIndex = null;

    private byte[] loadIndexHtml() throws IOException {
        if (cachedIndex != null) return cachedIndex;
        synchronized (SpaForwardController.class) {
            if (cachedIndex == null) {
                Resource res = new ClassPathResource(CP_BASE + "index.html");
                cachedIndex = res.getInputStream().readAllBytes();
            }
        }
        return cachedIndex;
    }

    /** /desktop 或 /desktop/ */
    @GetMapping(value = {"/desktop", "/desktop/"}, produces = MediaType.TEXT_HTML_VALUE)
    @ResponseBody
    public ResponseEntity<byte[]> root() throws IOException {
        byte[] html = loadIndexHtml();
        return ResponseEntity.ok()
                .contentType(MediaType.TEXT_HTML)
                .contentLength(html.length)
                .body(html);
    }

    /** 所有 /desktop/** 路径 */
    @GetMapping("/desktop/**")
    @ResponseBody
    public ResponseEntity<byte[]> deep(HttpServletRequest request) throws IOException {
        String uri = request.getRequestURI();

        // assets/ 下的真实静态文件 → 读 jar 里的资源返回
        if (uri.contains("/desktop/assets/")) {
            String resourcePath = uri.substring(uri.indexOf("/desktop/assets/") + "/desktop/".length());
            return serveAsset(resourcePath);
        }

        // 其他路径 → SPA 路由兜底,返回 index.html
        byte[] html = loadIndexHtml();
        return ResponseEntity.ok()
                .contentType(MediaType.TEXT_HTML)
                .contentLength(html.length)
                .body(html);
    }

    /** 从 classpath:/static/desktop/assets/ 读文件 */
    private ResponseEntity<byte[]> serveAsset(String relativePath) throws IOException {
        Resource res = new ClassPathResource(CP_BASE + relativePath);
        if (!res.exists() || !res.isReadable()) {
            return ResponseEntity.notFound().build();
        }
        byte[] data = res.getInputStream().readAllBytes();
        MediaType ct = guessContentType(relativePath);
        return ResponseEntity.ok()
                .contentType(ct)
                .contentLength(data.length)
                .header(HttpHeaders.CACHE_CONTROL, "public, max-age=3600")
                .body(data);
    }

    /** 简单的 content-type 猜测 */
    private MediaType guessContentType(String path) {
        String lower = path.toLowerCase();
        if (lower.endsWith(".js"))   return MediaType.valueOf("application/javascript;charset=UTF-8");
        if (lower.endsWith(".css"))  return MediaType.valueOf("text/css;charset=UTF-8");
        if (lower.endsWith(".html")) return MediaType.TEXT_HTML;
        if (lower.endsWith(".json")) return MediaType.APPLICATION_JSON;
        if (lower.endsWith(".png"))  return MediaType.IMAGE_PNG;
        if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) return MediaType.IMAGE_JPEG;
        if (lower.endsWith(".svg"))  return MediaType.valueOf("image/svg+xml");
        if (lower.endsWith(".woff")) return MediaType.valueOf("font/woff");
        if (lower.endsWith(".woff2"))return MediaType.valueOf("font/woff2");
        return MediaType.APPLICATION_OCTET_STREAM;
    }
}
