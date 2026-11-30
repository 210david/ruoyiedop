package com.ruoyi.mk.config;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.mk.mapper.MkStockPolicyMapper;
import com.ruoyi.system.service.ISysConfigService;

/**
 * 全局库存政策：统一控制 WMS 仓储、营销销售开单/换货、采购退货等所有出库扣减是否允许负库存。
 *
 * <p>取值优先级（从高到低）：</p>
 * <ol>
 *   <li>仓库级策略 wms_warehouse.allow_negative（1=允许负库存，0=不允许，空=跟随全局）</li>
 *   <li>全局参数 wms.stock.allowNegative（1/true=允许，0/false=不允许）</li>
 *   <li>均未配置时默认不允许负库存（严格校验）</li>
 * </ol>
 *
 * <p>控制时点：草稿不校验，仅在提交/审核/过账等实际扣减库存的动作时校验。</p>
 *
 * @author ruoyi
 */
@Component
public class StockPolicy
{
    /** 全局库存政策参数键：是否允许负库存 */
    public static final String KEY_ALLOW_NEGATIVE = "wms.stock.allowNegative";

    @Autowired
    private ISysConfigService configService;

    @Autowired
    private MkStockPolicyMapper stockPolicyMapper;

    /**
     * 是否允许负库存（true=库存不足时允许扣成负数；false=库存不足直接拦截）
     *
     * @param warehouseId 仓库ID，可为空（为空时只按全局策略判断）
     */
    public boolean isAllowNegative(Long warehouseId)
    {
        // 1. 仓库级覆盖优先
        if (warehouseId != null)
        {
            String warehouseValue = stockPolicyMapper.selectWarehouseAllowNegative(warehouseId);
            if (warehouseValue != null && !warehouseValue.trim().isEmpty())
            {
                return "1".equals(warehouseValue.trim());
            }
        }
        // 2. 全局参数
        String globalValue = trim(configService.selectConfigByKey(KEY_ALLOW_NEGATIVE));
        if (globalValue != null)
        {
            return "1".equals(globalValue) || "true".equalsIgnoreCase(globalValue);
        }
        // 3. 默认严格校验，不允许负库存
        return false;
    }

    /**
     * 是否需要严格校验库存（不允许负库存）
     */
    public boolean isCheckStock(Long warehouseId)
    {
        return !isAllowNegative(warehouseId);
    }

    private String trim(String value)
    {
        if (value == null)
        {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
