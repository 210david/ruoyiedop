package com.ruoyi.mk.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.mk.domain.MkPricePolicy;

/**
 * 价格政策 Service接口
 *
 * @author ruoyi
 */
public interface IMkPricePolicyService
{
    public List<MkPricePolicy> selectPolicyList(MkPricePolicy policy);

    public MkPricePolicy selectPolicyById(Long policyId);

    public int insertPolicy(MkPricePolicy policy);

    public int updatePolicy(MkPricePolicy policy);

    /** 价格锁定开关：锁定后单据回写不再覆盖该客户+商品的政策价 */
    public int changePriceLock(Long policyId, String priceLocked);

    public int deletePolicyByIds(Long[] policyIds);

    /**
     * 下单统一取价（阶段2切流后）：
     * 客户商品价目价(type4，最高) → 客户专价(type1) → 经销商供货价(type3) → 等级价(type2) → 无政策
     * 返回 {unitPrice, source, policyNo}
     */
    public Map<String, Object> applyPrice(Long customerId, Long materialId);

    /** 价格同步：取 type4 政策（含已删除），供客户商品价格页写操作同步使用 */
    public MkPricePolicy selectType4ForSync(Long customerId, Long materialId);

    /** 导入/客户价格维护校验：同一客户+商品是否已存在客户专价政策 */
    public MkPricePolicy selectCustomerPolicyByMaterial(Long customerId, Long materialId);

    /**
     * 价格同步：新增/更新 type4 政策（客户商品价目价），返回政策ID
     * 用于客户商品价格页增删改与单据回写，保证 type4 与旧表始终一致
     */
    public Long syncType4Price(Long customerId, Long materialId, java.math.BigDecimal unitPrice,
                               String priceLocked, String status, String delFlag, String operName);
}
