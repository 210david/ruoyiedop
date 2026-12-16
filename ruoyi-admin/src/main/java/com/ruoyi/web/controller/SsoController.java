package com.ruoyi.web.controller;

import java.io.IOException;
import java.util.Set;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Anonymous;
import com.ruoyi.common.core.domain.entity.SysUser;
import com.ruoyi.common.core.domain.model.LoginUser;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.framework.web.service.TokenService;
import com.ruoyi.system.service.ISysMenuService;
import com.ruoyi.system.service.ISysUserService;

/**
 * SSO 单点登录跳转接口
 *
 * 用途：钉钉 / 企业微信 / 其他门户的 H5 卡片点击后，
 *       带固定 username 参数到此接口 → 后端生成临时 JWT → 302 跳 ruoyi-ui 对应模块页面（已自动登录）。
 *
 * 调用示例（钉钉工作台卡片 URL）：
 *   http://服务器IP:82/sso/redirect?username=fengmeng&module=/wms
 *   → 302 → http://服务器IP:8082/wms?ssoToken=eyJ...
 *
 * 安全说明：
 *   - 接口加 @Anonymous（无鉴权，任何人可访问）
 *   - 简易版本不校验签名，仅内网使用；公网暴露需加 appKey/sign 校验
 *   - token 默认有效期 = sys_token 配置（通常 30min）
 *
 * @author ruoyi
 */
@Anonymous  // 免登录白名单（PermitAllUrlProperties 自动扫描加入 permitAll）
@RestController
@RequestMapping("/sso")
public class SsoController
{
    /** ruoyi-ui 前端地址（从配置读，生产环境可配域名） */
    private static final String RUOYI_UI_BASE = "http://localhost:8082";

    /** 默认跳转模块：没传 module 就跳工作台首页 */
    private static final String DEFAULT_MODULE = "/index";

    @Autowired
    private ISysUserService userService;

    @Autowired
    private ISysMenuService menuService;

    @Autowired
    private TokenService tokenService;

    /**
     * SSO 重定向入口
     *
     * @param username EDOP 登录用户名（必填）
     * @param module   跳转的 ruoyi-ui 模块 path（可选，如 /wms /business-map/index）
     * @param target   前端地址（可选，覆盖默认 RUOYI_UI_BASE）
     */
    @GetMapping("/redirect")
    public void redirect(
            @RequestParam(required = false) String username,
            @RequestParam(required = false) String module,
            @RequestParam(required = false) String target,
            HttpServletResponse response) throws IOException
    {
        response.setContentType("application/json;charset=UTF-8");

        // 0. 基本参数校验
        if (StringUtils.isEmpty(username))
        {
            response.setStatus(400);
            response.getWriter().write("{\"code\":400,\"msg\":\"username 参数必填\"}");
            return;
        }

        // 1. 查用户
        SysUser user = userService.selectUserByUserName(username);
        if (user == null)
        {
            response.setStatus(404);
            response.getWriter().write("{\"code\":404,\"msg\":\"用户不存在\"}");
            return;
        }
        if ("1".equals(user.getStatus()))
        {
            response.setStatus(403);
            response.getWriter().write("{\"code\":403,\"msg\":\"用户已停用\"}");
            return;
        }

        // 2. 构建 LoginUser（含权限）
        Set<String> permissions = menuService.selectMenuPermsByUserId(user.getUserId());
        LoginUser loginUser = new LoginUser(user.getUserId(), user.getDeptId(), user, permissions);

        // 3. 生成 JWT token
        String jwt = tokenService.createToken(loginUser);

        // 4. 拼跳转 URL → 302 重定向
        String modulePath = StringUtils.isNotEmpty(module) ? module : DEFAULT_MODULE;
        if (!modulePath.startsWith("/")) modulePath = "/" + modulePath;
        String base = StringUtils.isNotEmpty(target) ? target.trim() : RUOYI_UI_BASE;
        if (base.endsWith("/")) base = base.substring(0, base.length() - 1);

        String redirectUrl = base + modulePath + "?ssoToken=" + jwt;
        response.sendRedirect(redirectUrl);
    }

    /**
     * 健康检查（给钉钉卡片验证可达性用）
     */
    @GetMapping("/ping")
    public String ping()
    {
        return "pong";
    }
}
