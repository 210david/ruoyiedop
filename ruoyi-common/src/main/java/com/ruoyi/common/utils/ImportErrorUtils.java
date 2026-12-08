package com.ruoyi.common.utils;

import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Excel 导入失败原因翻译工具。
 * 把数据库/框架层抛出的原始异常（SQL 唯一键冲突、MyBatis 报错等）
 * 转换为用户可读的中文提示，避免导入结果弹窗直接展示程序代码。
 */
public class ImportErrorUtils
{
    /** 从 Duplicate entry 'XXX' 中提取重复值 */
    private static final Pattern DUPLICATE_ENTRY_PATTERN = Pattern.compile("Duplicate entry '([^']*)'");

    private ImportErrorUtils()
    {
    }

    /**
     * 将导入过程中的底层异常转换为用户可读的失败原因
     */
    public static String friendly(Exception e)
    {
        String msg = e.getMessage();
        if (StringUtils.isEmpty(msg))
        {
            return "未知错误";
        }
        // 数据库唯一键冲突
        if (msg.contains("Duplicate entry"))
        {
            Matcher matcher = DUPLICATE_ENTRY_PATTERN.matcher(msg);
            String value = matcher.find() ? matcher.group(1) : "";
            if (msg.contains("_code"))
            {
                return "系统生成的编码「" + value + "」已存在，请检查编码规则设置或修改后重新导入";
            }
            return "数据重复：「" + value + "」已存在，请修改后重新导入";
        }
        // MyBatis/数据库包装异常：只保留根因，不再包含堆栈或 ### 标记
        if (msg.contains("###") || msg.contains("Error updating database"))
        {
            int idx = msg.indexOf("Cause:");
            String cause = idx >= 0 ? msg.substring(idx + "Cause:".length()).trim() : "";
            int end = cause.indexOf("###");
            if (end > 0)
            {
                cause = cause.substring(0, end).trim();
            }
            if (StringUtils.isNotEmpty(cause))
            {
                cause = cause.length() > 120 ? cause.substring(0, 120) + "..." : cause;
                return "系统异常：" + cause;
            }
            return "系统异常，保存数据失败，请联系管理员查看后台日志";
        }
        // 其他业务异常：原文展示（ServiceException 等本身已是可读提示）
        return msg.length() > 200 ? msg.substring(0, 200) + "..." : msg;
    }
}
