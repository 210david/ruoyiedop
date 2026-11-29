package com.ruoyi.mk.config;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.system.service.ISysConfigService;

/**
 * 库存政策开关：营销业务（一键发货/一键换货/换货作废）是否严格校验库存。
 * 系统参数键 mk.stock.checkStock，值为 true/false，默认 false（允许负库存，与历史行为保持一致）。
 *
 * @author ruoyi
 */
@Component
public class MkStockPolicy
{
    /** 系统参数键 */
    public static final String KEY = "mk.stock.checkStock";

    @Autowired
    private ISysConfigService configService;

    /**
     * 是否严格校验库存（true=不足拦截；false=允许负库存）
     */
    public boolean isCheckStock()
    {
        String value = configService.selectConfigByKey(KEY);
        return "true".equalsIgnoreCase(value == null ? null : value.trim());
    }
}
