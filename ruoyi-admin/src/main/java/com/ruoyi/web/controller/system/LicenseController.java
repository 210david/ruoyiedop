package com.ruoyi.web.controller.system;

import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONObject;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.system.service.ISysConfigService;
import com.ruoyi.web.core.license.LicenseManager;

/**
 * 系统授权管理（License）
 *
 * 授权规则（强制生效）：
 * 1. 未导入授权 = 试用模式，不阻断使用，页面持续提示；
 * 2. 授权已过期 / 签名校验失败 / 数据异常 = 拦截器阻断业务接口（见 LicenseCheckInterceptor）；
 * 3. 授权有效时限制启用用户数不得超过 maxUsers（见 SysUserController）。
 *
 * License 文件格式（参考泛微密文授权文件，由厂商侧打包工具生成，内容不可阅读篡改）：
 *   文件内容 = "EDOP-LIC-V1." + Base64( iv(12B) + AES-256-GCM(授权JSON) )
 *   授权 JSON 明文结构：
 * {
 *   "customer": "客户名称",
 *   "product":  "EDOP YDDF",
 *   "machine":  "机器标识码（与页面展示一致）",
 *   "maxUsers": 50,
 *   "issuedAt": "2026-11-28",
 *   "expireAt": "2027-11-28",
 *   "sign":     "RSA-SHA256(以上字段按固定顺序拼接) 的 Base64 签名"
 * }
 * 加密：AES-256-GCM（密钥由内置种子 SHA-256 派生，与打包工具一致）；明文 JSON 仅作旧版兼容导入。
 *
 * 验签公钥内置（X.509 SPKI），私钥保留在厂商侧，部署包中不含私钥。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/system/license")
public class LicenseController extends BaseController
{
    private static final Logger log = LoggerFactory.getLogger(LicenseController.class);

    @Autowired
    private LicenseManager licenseManager;

    @Autowired
    private ISysConfigService configService;

    /**
     * 授权状态快检（登录即可访问，供前端路由守卫判断是否强制进入独立授权页）
     */
    @GetMapping("/status")
    public AjaxResult status()
    {
        Map<String, Object> data = new HashMap<>();
        data.put("blocked", !licenseManager.isBusinessAllowed());
        data.put("reason", licenseManager.blockReason());
        return success(data);
    }

    /**
     * 查询授权信息与状态（含机器标识码）
     */
    @PreAuthorize("@ss.hasPermi('system:license:query')")
    @GetMapping("/info")
    public AjaxResult info()
    {
        return success(licenseManager.buildInfoMap());
    }

    /**
     * 导入授权文件（支持加密 .lic 密文与明文 JSON 兼容，验签通过后保存）
     */
    @Log(title = "系统授权", businessType = BusinessType.IMPORT)
    @PreAuthorize("@ss.hasPermi('system:license:import')")
    @PostMapping("/import")
    public AjaxResult importLicense(@RequestParam("file") MultipartFile file)
    {
        if (file == null || file.isEmpty())
        {
            return error("请选择授权文件");
        }
        String content;
        try
        {
            content = new String(file.getBytes(), StandardCharsets.UTF_8);
        }
        catch (Exception e)
        {
            return error("授权文件读取失败：" + e.getMessage());
        }
        // 优先按密文格式（EDOP-LIC-V1.）解密，失败则按明文 JSON 兼容处理
        JSONObject license = licenseManager.decryptLicense(content);
        if (license == null)
        {
            try
            {
                license = JSON.parseObject(content);
            }
            catch (Exception e)
            {
                return error("授权文件格式错误，应为服务商签发的加密授权文件（.lic）");
            }
        }
        if (license == null || !licenseManager.verifySign(license))
        {
            return error("授权文件验签失败：文件无效或已被篡改，请向服务商重新获取");
        }
        if (StringUtils.isEmpty(license.getString("machine")) || !licenseManager.machineCode().equals(license.getString("machine")))
        {
            return error("授权文件与当前服务器不匹配（机器标识码不一致），请用本页展示的标识码向服务商重新申请");
        }
        int remaining = licenseManager.remainingDays(license.getString("expireAt"));
        if (remaining < 0)
        {
            return error("授权文件已过期（有效期至 " + license.getString("expireAt") + "），请向服务商重新获取");
        }
        // 持久化（sys_config），签名原文需保持字段顺序，这里整体存储
        configService.updateConfigByKeyForced(LicenseManager.CONFIG_KEY, content.trim());
        log.info("系统授权导入成功: customer={}, expireAt={}（操作人: {}）",
                license.getString("customer"), license.getString("expireAt"), getUsername());
        Map<String, Object> data = new HashMap<>();
        data.put("customer", license.getString("customer"));
        data.put("expireAt", license.getString("expireAt"));
        data.put("remainingDays", remaining);
        return AjaxResult.success("授权导入成功，已生效", data);
    }
}
