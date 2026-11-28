package com.ruoyi.web.controller.system;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.security.KeyFactory;
import java.security.MessageDigest;
import java.security.PublicKey;
import java.security.Signature;
import java.security.spec.X509EncodedKeySpec;
import java.util.ArrayList;
import java.util.Base64;
import java.util.HashMap;
import java.util.List;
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
import com.ruoyi.common.config.RuoYiConfig;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.system.service.ISysConfigService;
import com.ruoyi.system.service.ISysUserService;
import com.ruoyi.common.core.domain.entity.SysUser;

/**
 * 系统授权管理（License）
 *
 * 定位（本期）：授权信息展示 + License 文件导入，不阻断登录和功能（仅展示不硬控）。
 * 授权文件由厂商侧离线工具生成（scripts/license_gen.py），客户环境仅导入验签。
 *
 * License 文件格式（JSON）：
 * {
 *   "customer": "客户名称",
 *   "product":  "EDOP YDDF",
 *   "machine":  "机器标识码（与页面展示一致）",
 *   "maxUsers": 50,
 *   "issuedAt": "2026-11-28",
 *   "expireAt": "2027-11-28",
 *   "sign":     "RSA-SHA256(以上字段按固定顺序拼接) 的 Base64 签名"
 * }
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

    /** 授权信息在 sys_config 中的键名 */
    private static final String CONFIG_KEY = "system.license.data";

    /** 内置验签公钥（X.509 SPKI，Base64） */
    private static final String LICENSE_PUBLIC_KEY =
        "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAu4KohzQTItvR36CUhl+0"
      + "cn/qYCn4SXvuYblhqReNajltrj1/loBZYhKYfW/OqS4wPUtN4l57TCvCoA6vGi4q"
      + "iHaU2bt+3yXiu9ROEbuc8SCIuCxQENHVVlHR6lpSaSELDPWSxB9MoEArflIsudqr"
      + "lA4tJWSLsa7gyceOg4cBEXZPue86SP9cfjU08tRMi6M/rhrEsTCtOa014eJhmYBn"
      + "3flDAHAM1sYjZflF/JlmFmRBnqeDZCQUHG7II9nmNRYlC8pALFdQudVGPluoQKLo"
      + "3bjM97e8owxCIt2Qviz+OqhoJkbwHaNvcm+fwMkJ5EGNlg2tflDd/6MqnecShoEA"
      + "3wIDAQAB";

    @Autowired
    private RuoYiConfig ruoyiConfig;

    @Autowired
    private ISysConfigService configService;

    @Autowired
    private ISysUserService userService;

    /**
     * 查询授权信息与状态（含机器标识码）
     */
    @PreAuthorize("@ss.hasPermi('system:license:query')")
    @GetMapping("/info")
    public AjaxResult info()
    {
        Map<String, Object> result = new HashMap<>();
        result.put("machineCode", machineCode());
        result.put("productName", ruoyiConfig.getName());
        result.put("productVersion", ruoyiConfig.getVersion());
        String raw = configService.selectConfigByKey(CONFIG_KEY);
        if (StringUtils.isEmpty(raw))
        {
            result.put("licensed", false);
            result.put("statusText", "未授权");
            return success(result);
        }
        JSONObject license;
        try
        {
            license = JSON.parseObject(raw);
        }
        catch (Exception e)
        {
            result.put("licensed", false);
            result.put("statusText", "授权数据异常");
            return success(result);
        }
        boolean signOk = verifySign(license);
        String expireAt = license.getString("expireAt");
        int remainingDays = remainingDays(expireAt);
        boolean expired = remainingDays < 0;

        result.put("licensed", signOk);
        result.put("customer", license.getString("customer"));
        result.put("product", license.getString("product"));
        result.put("maxUsers", license.getInteger("maxUsers"));
        result.put("issuedAt", license.getString("issuedAt"));
        result.put("expireAt", expireAt);
        result.put("remainingDays", remainingDays);
        result.put("currentUsers", countEnabledUsers());
        result.put("signValid", signOk);
        // 状态判定：签名无效 > 已过期 > 即将到期(30天内) > 正常
        if (!signOk)
        {
            result.put("statusText", "签名校验失败");
        }
        else if (expired)
        {
            result.put("statusText", "已过期");
        }
        else if (remainingDays <= 30)
        {
            result.put("statusText", "即将到期");
        }
        else
        {
            result.put("statusText", "正常");
        }
        return success(result);
    }

    /**
     * 导入授权文件（上传 JSON 文件，验签通过后保存）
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
        JSONObject license;
        try
        {
            license = JSON.parseObject(content);
        }
        catch (Exception e)
        {
            return error("授权文件格式错误，应为 JSON 文件");
        }
        if (!verifySign(license))
        {
            return error("授权文件验签失败：文件无效或已被篡改，请向服务商重新获取");
        }
        if (StringUtils.isEmpty(license.getString("machine")) || !machineCode().equals(license.getString("machine")))
        {
            return error("授权文件与当前服务器不匹配（机器标识码不一致），请用本页展示的标识码向服务商重新申请");
        }
        int remaining = remainingDays(license.getString("expireAt"));
        if (remaining < 0)
        {
            return error("授权文件已过期（有效期至 " + license.getString("expireAt") + "），请向服务商重新获取");
        }
        // 压缩后持久化（sys_config），签名原文需保持字段顺序，这里整体存储
        configService.updateConfigByKeyForced(CONFIG_KEY, content.trim());
        log.info("系统授权导入成功: customer={}, expireAt={}（操作人: {}）",
                license.getString("customer"), license.getString("expireAt"), getUsername());
        Map<String, Object> data = new HashMap<>();
        data.put("customer", license.getString("customer"));
        data.put("expireAt", license.getString("expireAt"));
        data.put("remainingDays", remaining);
        return AjaxResult.success("授权导入成功，已生效", data);
    }

    // ==================== 私有方法 ====================

    /**
     * 机器标识码：主板/主机特征摘要（SHA-256 前 16 位大写）
     * 取值顺序：环境变量 EDOP_MACHINE_CODE（容器/特殊部署可注入） > 系统属性 > 主机名+OS
     */
    private String machineCode()
    {
        String env = System.getenv("EDOP_MACHINE_CODE");
        String source;
        if (StringUtils.isNotEmpty(env))
        {
            source = env;
        }
        else
        {
            String host = System.getenv("COMPUTERNAME");
            if (StringUtils.isEmpty(host))
            {
                host = System.getenv("HOSTNAME");
            }
            if (StringUtils.isEmpty(host))
            {
                host = "unknown-host";
            }
            source = host + "|" + System.getProperty("os.name") + "|" + System.getProperty("os.arch");
        }
        return sha256Hex(source).substring(0, 16).toUpperCase();
    }

    private String sha256Hex(String text)
    {
        try
        {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(text.getBytes(StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder();
            for (byte b : hash)
            {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        }
        catch (Exception e)
        {
            throw new RuntimeException("SHA-256 不可用", e);
        }
    }

    /** 验签：按 customer|product|machine|maxUsers|issuedAt|expireAt 顺序拼接后 RSA-SHA256 校验 */
    private boolean verifySign(JSONObject license)
    {
        String sign = license.getString("sign");
        if (StringUtils.isEmpty(sign))
        {
            return false;
        }
        String payload = license.getString("customer") + "|" + license.getString("product") + "|"
                + license.getString("machine") + "|" + license.getIntValue("maxUsers") + "|"
                + license.getString("issuedAt") + "|" + license.getString("expireAt");
        try
        {
            byte[] pubBytes = Base64.getDecoder().decode(LICENSE_PUBLIC_KEY);
            PublicKey publicKey = KeyFactory.getInstance("RSA")
                    .generatePublic(new X509EncodedKeySpec(pubBytes));
            Signature verifier = Signature.getInstance("SHA256withRSA");
            verifier.initVerify(publicKey);
            verifier.update(payload.getBytes(StandardCharsets.UTF_8));
            return verifier.verify(Base64.getDecoder().decode(sign));
        }
        catch (Exception e)
        {
            log.warn("授权验签异常: {}", e.getMessage());
            return false;
        }
    }

    /** 距 expireAt（yyyy-MM-dd）的剩余天数，已过期为负数 */
    private int remainingDays(String expireAt)
    {
        if (StringUtils.isEmpty(expireAt))
        {
            return Integer.MIN_VALUE;
        }
        try
        {
            long millis = java.sql.Date.valueOf(expireAt).getTime()
                    - new java.util.Date().getTime();
            return (int) Math.floorDiv(millis, 24L * 3600 * 1000);
        }
        catch (Exception e)
        {
            return Integer.MIN_VALUE;
        }
    }

    /** 当前启用状态的用户数 */
    private long countEnabledUsers()
    {
        SysUser query = new SysUser();
        query.setStatus("0");
        return userService.selectUserList(query).size();
    }
}
