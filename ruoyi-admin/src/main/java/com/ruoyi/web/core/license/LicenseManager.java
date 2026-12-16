package com.ruoyi.web.core.license;

import java.nio.charset.StandardCharsets;
import java.security.KeyFactory;
import java.security.MessageDigest;
import java.security.PublicKey;
import java.security.Signature;
import java.security.spec.X509EncodedKeySpec;
import java.util.Arrays;
import java.util.Base64;
import java.util.HashMap;
import java.util.Map;
import javax.crypto.Cipher;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONObject;
import com.ruoyi.common.config.RuoYiConfig;
import com.ruoyi.common.core.domain.entity.SysUser;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.system.service.ISysConfigService;
import com.ruoyi.system.service.ISysUserService;

/**
 * 系统授权管理器（License）
 *
 * 授权规则（强制生效）：
 * 1. 未导入授权 = 阻断业务接口，仅放行登录与授权管理相关接口（保证可登录导入授权）；
 * 2. 授权已过期 / 签名校验失败 = 同样阻断业务接口；
 * 3. 授权有效时限制启用用户数不得超过 maxUsers（新增/启用用户时校验）。
 *
 * 授权文件由厂商侧离线工具生成（scripts/license_gen.py），客户环境仅导入验签。
 * 授权数据持久化于 sys_config：system.license.data。
 *
 * @author ruoyi
 */
@Component
public class LicenseManager
{
    private static final Logger log = LoggerFactory.getLogger(LicenseManager.class);

    /** 授权信息在 sys_config 中的键名 */
    public static final String CONFIG_KEY = "system.license.data";

    /** 加密授权文件前缀（参考泛微密文授权文件：文件内容整体加密，不可阅读篡改） */
    public static final String LIC_FORMAT_PREFIX = "EDOP-LIC-V1.";

    /** 授权文件加密种子（分片存储，前后端一致；SHA-256 派生 AES-256 密钥） */
    private static final String[] LIC_AES_SEED_PARTS = {
        "E9d0~L1c#ense$K4y", "@2026!EDOP&Pack", "*V1^Secure(Seed)"
    };

    /** 内置验签公钥（X.509 SPKI，Base64） */
    private static final String LICENSE_PUBLIC_KEY =
        "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAydTsFzwr7mKrkdcrIXIi"
      + "tdN3xa9kYbpffG7Voco8xTfdBgxFYxNMTeRLf8wtFWVhRpseez8peCass3S6v5L/"
      + "j03aOxMDACc42GDyWFQJAMbcciD5tniAPzCzVcFJZcI9OVVnhmahL7BIjK7gKctc"
      + "dkCnGFI5IPuTPnpUJ/Va4YUa/OGIgQ2u1ru+N+qd6TNfppNjm7n93cs9X14Np1VK"
      + "zYz5Iu8IuXzTacBO/NXRelVRuvv4mvtXgGfytcP5AfM3TFi5PS02Tx8czjdHL7o0"
      + "HoXMqHle1w6TC2sPCnjsi7CnX8av9ay2RLgLnFyc1oaGuJ6NFW2J46nF/Fqslsfv"
      + "0QIDAQAB";

    /** 授权校验总开关：false = 完全停用授权校验（不阻断业务接口、不限制启用用户数、不强制授权页） */
    @Value("${edop.license.enabled:true}")
    private boolean licenseEnabled;

    @Autowired
    private RuoYiConfig ruoyiConfig;

    @Autowired
    private ISysConfigService configService;

    @Autowired
    private ISysUserService userService;

    /**
     * 业务接口是否放行：
     * 授权有效 → 放行；未授权 / 已过期 / 签名校验失败 / 数据异常 → 阻断
     * （未授权时管理员登录后由登录页引导至独立授权页 /licenseActivate 导入授权文件）
     */
    public boolean isBusinessAllowed()
    {
        if (!licenseEnabled)
        {
            return true;
        }
        LicenseState state = loadState();
        return state.allowed;
    }

    /** 阻断时给前端展示的原因 */
    public String blockReason()
    {
        if (!licenseEnabled)
        {
            return "";
        }
        LicenseState state = loadState();
        return state.blockReason;
    }

    /** 授权的 maxUsers（未授权或无此字段返回 null，不限制） */
    public Integer getMaxUsers()
    {
        if (!licenseEnabled)
        {
            return null;
        }
        LicenseState state = loadState();
        return state.licensed ? state.maxUsers : null;
    }

    /** 授权是否有效（验签通过、机器码匹配且未过期） */
    public boolean isLicensed()
    {
        if (!licenseEnabled)
        {
            return true;
        }
        LicenseState state = loadState();
        return state.licensed && state.signOk && !state.expired
                && StringUtils.isNotEmpty(state.machine) && machineCode().equals(state.machine);
    }

    /** 从 sys_config 原文解析授权 JSON（兼容密文与明文两种存储格式） */
    private JSONObject parseStored(String raw)
    {
        if (StringUtils.isEmpty(raw))
        {
            return null;
        }
        JSONObject license = decryptLicense(raw);
        if (license != null)
        {
            return license;
        }
        try
        {
            return JSON.parseObject(raw);
        }
        catch (Exception e)
        {
            return null;
        }
    }

    /**
     * 组装授权页面展示信息（含机器标识码、状态判定）
     */
    public Map<String, Object> buildInfoMap()
    {
        Map<String, Object> result = new HashMap<>();
        result.put("machineCode", machineCode());
        result.put("productName", ruoyiConfig.getName());
        result.put("productVersion", ruoyiConfig.getVersion());
        result.put("enabled", licenseEnabled);
        if (!licenseEnabled)
        {
            // 开关关闭：授权页仅作信息展示，不再提示未授权
            result.put("licensed", true);
            result.put("statusText", "授权校验已关闭");
            return result;
        }
        JSONObject license = parseStored(configService.selectConfigByKey(CONFIG_KEY));
        if (license == null)
        {
            result.put("licensed", false);
            result.put("statusText", "未授权");
            return result;
        }
        boolean signOk = verifySign(license);
        String expireAt = license.getString("expireAt");
        int remaining = remainingDays(expireAt);
        boolean expired = remaining < 0;
        boolean machineOk = StringUtils.isNotEmpty(license.getString("machine"))
                && machineCode().equals(license.getString("machine"));

        result.put("licensed", signOk && machineOk);
        result.put("customer", license.getString("customer"));
        result.put("product", license.getString("product"));
        result.put("maxUsers", license.getInteger("maxUsers"));
        result.put("issuedAt", license.getString("issuedAt"));
        result.put("expireAt", expireAt);
        result.put("remainingDays", remaining);
        result.put("currentUsers", countEnabledUsers());
        result.put("signValid", signOk);
        result.put("machineValid", machineOk);
        // 状态判定：签名无效 > 机器码不匹配 > 已过期 > 即将到期(30天内) > 正常
        if (!signOk)
        {
            result.put("statusText", "签名校验失败");
        }
        else if (!machineOk)
        {
            result.put("statusText", "机器码不匹配");
        }
        else if (expired)
        {
            result.put("statusText", "已过期");
        }
        else if (remaining <= 30)
        {
            result.put("statusText", "即将到期");
        }
        else
        {
            result.put("statusText", "正常");
        }
        return result;
    }

    /**
     * 启用用户数校验：授权有效且启用用户数已满时返回错误提示，否则返回 null
     *
     * @param status 目标用户状态（"0" 启用）
     * @param userId 目标用户编号（新增时为 null）
     */
    public String checkUserLimit(String status, Long userId)
    {
        if (!licenseEnabled)
        {
            return null;
        }
        if (!"0".equals(status))
        {
            return null;
        }
        LicenseState state = loadState();
        if (!state.licensed || !state.signOk || state.expired || state.maxUsers == null)
        {
            return null;
        }
        // 目标用户当前已启用：改资料不占用新名额，放行
        if (userId != null)
        {
            SysUser exist = userService.selectUserById(userId);
            if (exist != null && "0".equals(exist.getStatus()))
            {
                return null;
            }
        }
        long enabled = countEnabledUsers();
        if (enabled >= state.maxUsers)
        {
            return "授权用户数已达上限（" + state.maxUsers + " 个），无法继续启用用户，请联系服务商扩容授权";
        }
        return null;
    }

    // ==================== 授权文件加解密 ====================

    /** 授权文件加密种子（前后端一致） */
    private static String aesSeed()
    {
        return LIC_AES_SEED_PARTS[0] + LIC_AES_SEED_PARTS[1] + LIC_AES_SEED_PARTS[2];
    }

    /** 由种子 SHA-256 派生 AES-256 密钥（与打包工具 Web Crypto 推导一致） */
    private SecretKey deriveAesKey()
    {
        try
        {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] keyBytes = digest.digest(aesSeed().getBytes(StandardCharsets.UTF_8));
            return new SecretKeySpec(keyBytes, "AES");
        }
        catch (Exception e)
        {
            throw new RuntimeException("AES 密钥派生失败", e);
        }
    }

    /**
     * 解密授权文件内容（泛微模式：文件整体为 AES-256-GCM 密文，内容不可阅读篡改）
     * 格式：EDOP-LIC-V1.{Base64(iv(12B) + cipherText+tag)}
     *
     * @return 解密出的授权 JSON；非密文格式（明文 JSON 兼容）返回 null
     */
    public JSONObject decryptLicense(String content)
    {
        if (content == null)
        {
            return null;
        }
        String text = content.trim();
        if (!text.startsWith(LIC_FORMAT_PREFIX))
        {
            return null;
        }
        try
        {
            byte[] data = Base64.getDecoder().decode(text.substring(LIC_FORMAT_PREFIX.length()));
            byte[] iv = Arrays.copyOfRange(data, 0, 12);
            byte[] cipherText = Arrays.copyOfRange(data, 12, data.length);
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, deriveAesKey(), new GCMParameterSpec(128, iv));
            byte[] plain = cipher.doFinal(cipherText);
            return JSON.parseObject(new String(plain, StandardCharsets.UTF_8));
        }
        catch (Exception e)
        {
            log.warn("授权文件解密失败: {}", e.getMessage());
            return null;
        }
    }

    // ==================== 状态解析 ====================

    private LicenseState loadState()
    {
        LicenseState state = new LicenseState();
        JSONObject license = parseStored(configService.selectConfigByKey(CONFIG_KEY));
        if (license == null)
        {
            // 未授权：阻断业务接口，仅放行登录与授权管理相关接口（见 LicenseCheckInterceptor 白名单）
            state.allowed = false;
            state.statusText = "未授权";
            state.blockReason = "系统未授权，请进入「系统管理 - 系统设置 - 系统授权」导入授权文件后再使用";
            return state;
        }
        state.signOk = verifySign(license);
        state.maxUsers = license.getInteger("maxUsers");
        state.expireAt = license.getString("expireAt");
        int remaining = remainingDays(state.expireAt);
        state.expired = remaining < 0;
        state.remainingDays = remaining;
        state.licensed = true;
        state.customer = license.getString("customer");
        state.machine = license.getString("machine");
        // 机器码绑定校验：签名合法但授权签发的机器码与本机不一致时视为无效
        // （防止授权记录随全量导库复制到其他服务器绕过导入校验）
        boolean machineOk = StringUtils.isNotEmpty(license.getString("machine"))
                && machineCode().equals(license.getString("machine"));
        if (!state.signOk)
        {
            state.allowed = false;
            state.statusText = "签名校验失败";
            state.blockReason = "系统授权签名校验失败，请进入「系统管理 - 系统设置 - 系统授权」重新导入有效授权文件";
        }
        else if (!machineOk)
        {
            state.allowed = false;
            state.statusText = "机器码不匹配";
            state.blockReason = "系统授权与当前服务器不匹配（机器标识码不一致），请用本页展示的标识码向服务商重新申请授权";
        }
        else if (state.expired)
        {
            state.allowed = false;
            state.statusText = "已过期";
            state.blockReason = "系统授权已过期（有效期至 " + state.expireAt + "），请导入新的授权文件后继续使用";
        }
        else if (remaining <= 30)
        {
            state.allowed = true;
            state.statusText = "即将到期";
        }
        else
        {
            state.allowed = true;
            state.statusText = "正常";
        }
        return state;
    }

    /** 授权解析状态（内部） */
    private static class LicenseState
    {
        boolean allowed;
        boolean licensed;
        boolean signOk;
        boolean expired;
        int remainingDays;
        Integer maxUsers;
        String expireAt;
        String customer;
        String machine;
        String statusText;
        String blockReason;
    }

    // ==================== 基础工具 ====================

    /**
     * 机器标识码：主板/主机特征摘要（SHA-256 前 16 位大写）
     * 取值顺序：环境变量 EDOP_MACHINE_CODE（容器/特殊部署可注入） > 系统属性 > 主机名+OS
     */
    public String machineCode()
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
    public boolean verifySign(JSONObject license)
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
    public int remainingDays(String expireAt)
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
    public long countEnabledUsers()
    {
        SysUser query = new SysUser();
        query.setStatus("0");
        return userService.selectUserList(query).size();
    }

    public RuoYiConfig getRuoYiConfig()
    {
        return ruoyiConfig;
    }
}
