package com.ruoyi.mk.mapper;

import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.mk.domain.MkPricePolicy;

/**
 * 价格政策 Mapper
 *
 * @author ruoyi
 */
public interface MkPricePolicyMapper
{
    public List<MkPricePolicy> selectPolicyList(MkPricePolicy policy);

    public MkPricePolicy selectPolicyById(Long policyId);

    /** 唯一性校验：同一客户/等级 + 同一商品是否已存在政策（excludeId 排除自身） */
    public MkPricePolicy selectDuplicatePolicy(@Param("priceType") String priceType,
                                               @Param("customerId") Long customerId,
                                               @Param("customerLevel") String customerLevel,
                                               @Param("materialId") Long materialId,
                                               @Param("excludeId") Long excludeId);

    /** 导入/客户价格维护校验：同一客户+商品是否已存在客户专价政策 */
    public MkPricePolicy selectCustomerPolicyByMaterial(@Param("customerId") Long customerId,
                                                        @Param("materialId") Long materialId);

    /** 取价：客户专价（启用+在有效期，取最新一条） */
    public MkPricePolicy selectCustomerPrice(@Param("customerId") Long customerId, @Param("materialId") Long materialId);

    /** 取价：等级价（启用+在有效期，取最新一条） */
    public MkPricePolicy selectLevelPrice(@Param("customerLevel") String customerLevel, @Param("materialId") Long materialId);

    /** 取价：经销商供货价（price_type=3，按经销层级匹配，启用+在有效期，取最新一条） */
    public MkPricePolicy selectDealerPrice(@Param("dealerLevel") String dealerLevel, @Param("materialId") Long materialId);

    /** 取价：客户商品价目价（price_type=4，切流后最高优先级，启用+在有效期，取最新一条） */
    public MkPricePolicy selectType4Price(@Param("customerId") Long customerId, @Param("materialId") Long materialId);

    /** 价格同步：按客户+商品查 type=4 政策（含已删除，用于 upsert 判断） */
    public MkPricePolicy selectType4ForSync(@Param("customerId") Long customerId, @Param("materialId") Long materialId);

    /** 价格同步：新增 type=4 政策（policy_no 由调用方生成） */
    public int insertType4Policy(MkPricePolicy policy);

    /** 价格同步：更新 type=4 政策单价/锁定/状态/删除标志 */
    public int updateType4Policy(MkPricePolicy policy);

    public int insertPolicy(MkPricePolicy policy);

    public int updatePolicy(MkPricePolicy policy);

    /** 仅更新价格锁定开关 */
    public int updatePriceLock(@Param("policyId") Long policyId, @Param("priceLocked") String priceLocked, @Param("updateBy") String updateBy);

    public int deletePolicyByIds(Long[] policyIds);
}
