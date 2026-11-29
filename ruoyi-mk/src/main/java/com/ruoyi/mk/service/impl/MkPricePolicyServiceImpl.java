package com.ruoyi.mk.service.impl;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.MkCustomer;
import com.ruoyi.mk.domain.MkPricePolicy;
import com.ruoyi.mk.mapper.MkCustomerMapper;
import com.ruoyi.mk.mapper.MkPricePolicyMapper;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mk.service.IMkPricePolicyService;

/**
 * 价格政策 Service实现
 *
 * @author ruoyi
 */
@Service
public class MkPricePolicyServiceImpl implements IMkPricePolicyService
{
    @Autowired
    private MkPricePolicyMapper mkPricePolicyMapper;

    @Autowired
    private MkCustomerMapper mkCustomerMapper;

    @Autowired
    private com.ruoyi.mk.mapper.MkCustomerPriceMapper mkCustomerPriceMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public List<MkPricePolicy> selectPolicyList(MkPricePolicy policy)
    {
        return mkPricePolicyMapper.selectPolicyList(policy);
    }

    @Override
    public MkPricePolicy selectPolicyById(Long policyId)
    {
        return mkPricePolicyMapper.selectPolicyById(policyId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertPolicy(MkPricePolicy policy)
    {
        validatePolicy(policy);
        checkDuplicate(policy, null);
        if (StringUtils.isEmpty(policy.getPolicyNo()))
        {
            policy.setPolicyNo(mkNumberRuleService.generateNumber("mk_price_policy"));
        }
        // 政策名称不再要求人工填写：为空时按 价格类型+客户/等级+商品 自动生成
        if (StringUtils.isEmpty(policy.getPolicyName()))
        {
            policy.setPolicyName(buildPolicyName(policy));
        }
        if (policy.getStatus() == null)
        {
            policy.setStatus("0");
        }
        policy.setCreateBy(com.ruoyi.common.utils.SecurityUtils.getUsername());
        return mkPricePolicyMapper.insertPolicy(policy);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updatePolicy(MkPricePolicy policy)
    {
        validatePolicy(policy);
        checkDuplicate(policy, policy.getPolicyId());
        // 名称已从界面移除，更新时统一按最新的 价格类型+客户/等级+商品 重新生成，避免旧名与新配置不一致
        policy.setPolicyName(buildPolicyName(policy));
        policy.setUpdateBy(com.ruoyi.common.utils.SecurityUtils.getUsername());
        return mkPricePolicyMapper.updatePolicy(policy);
    }

    /**
     * 自动生成政策名称：价格类型 + 客户名称/等级 + 商品名称
     * 例：专价-曲靖沃尔玛百货（麒麟店）-香辣酱 / 等级价-一级客户-豆瓣酱 / 供货价-一级-豆瓣酱
     */
    private String buildPolicyName(MkPricePolicy policy)
    {
        StringBuilder name = new StringBuilder();
        String type = policy.getPriceType();
        if ("1".equals(type))
        {
            name.append("专价-");
            if (StringUtils.isNotEmpty(policy.getCustomerName()))
            {
                name.append(policy.getCustomerName()).append("-");
            }
        }
        else if ("2".equals(type))
        {
            name.append("等级价-");
            String levelLabel = com.ruoyi.common.utils.DictUtils.getDictLabel("marketing_customer_level", policy.getCustomerLevel());
            name.append(StringUtils.isEmpty(levelLabel) ? StringUtils.defaultString(policy.getCustomerLevel()) : levelLabel).append("-");
        }
        else if ("3".equals(type))
        {
            name.append("供货价-");
            String levelLabel = com.ruoyi.common.utils.DictUtils.getDictLabel("mk_dealer_level", policy.getCustomerLevel());
            name.append(StringUtils.isEmpty(levelLabel) ? StringUtils.defaultString(policy.getCustomerLevel()) : levelLabel).append("-");
        }
        else
        {
            name.append("客户商品价目价");
            if (StringUtils.isNotEmpty(policy.getCustomerName()))
            {
                name.append("-").append(policy.getCustomerName());
            }
        }
        if (StringUtils.isNotEmpty(policy.getMaterialName()))
        {
            name.append(policy.getMaterialName());
        }
        String result = name.toString();
        // 去掉末尾多余的分隔符，并限制长度
        result = result.replaceAll("-+$", "");
        return result.length() > 100 ? result.substring(0, 100) : result;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int changePriceLock(Long policyId, String priceLocked)
    {
        if (!"0".equals(priceLocked) && !"1".equals(priceLocked))
        {
            throw new ServiceException("锁定状态不合法");
        }
        MkPricePolicy policy = mkPricePolicyMapper.selectPolicyById(policyId);
        if (policy == null)
        {
            throw new ServiceException("价格政策不存在");
        }
        if (!"4".equals(policy.getPriceType()) || policy.getCustomerId() == null)
        {
            throw new ServiceException("仅客户商品价目价支持价格锁定");
        }
        String operName = com.ruoyi.common.utils.SecurityUtils.getUsername();
        int rows = mkPricePolicyMapper.updatePriceLock(policyId, priceLocked, operName);
        // 同步客户商品价格旧表，保持两个页面的锁定状态一致
        mkCustomerPriceMapper.updatePriceLockByCustomerMaterial(policy.getCustomerId(), policy.getMaterialId(), priceLocked, operName);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePolicyByIds(Long[] policyIds)
    {
        return mkPricePolicyMapper.deletePolicyByIds(policyIds);
    }

    @Override
    public Map<String, Object> applyPrice(Long customerId, Long materialId)
    {
        Map<String, Object> result = new HashMap<>();
        if (materialId == null)
        {
            throw new ServiceException("商品不能为空");
        }
        // 0. 客户商品价目价（price_type=4，阶段2切流后最高优先级）
        //    该类型由 mk_customer_price 迁移而来，置于客户专价之前，确保切流前后价格不变
        if (customerId != null)
        {
            MkPricePolicy itemPrice = mkPricePolicyMapper.selectType4Price(customerId, materialId);
            if (itemPrice != null)
            {
                result.put("unitPrice", itemPrice.getUnitPrice());
                result.put("source", "客户商品价目价");
                result.put("policyNo", itemPrice.getPolicyNo());
                return result;
            }
        }
        // 1. 客户专价
        if (customerId != null)
        {
            MkPricePolicy custPolicy = mkPricePolicyMapper.selectCustomerPrice(customerId, materialId);
            if (custPolicy != null)
            {
                result.put("unitPrice", custPolicy.getUnitPrice());
                result.put("source", "客户专价");
                result.put("policyNo", custPolicy.getPolicyNo());
                return result;
            }
            MkCustomer customer = mkCustomerMapper.selectCustomerById(customerId);
            // 2. 经销商供货价（仅经销商客户，按经销层级匹配，插在客户专价与等级价之间）
            if (customer != null && MkCustomer.TYPE_DEALER.equals(customer.getCustomerType()))
            {
                // 经销层级随上级推导：无上级=一级(1)，有上级=二级(2)
                String dealerLevel = customer.getParentCustomerId() == null ? "1" : "2";
                MkPricePolicy dealerPolicy = mkPricePolicyMapper.selectDealerPrice(dealerLevel, materialId);
                if (dealerPolicy != null)
                {
                    result.put("unitPrice", dealerPolicy.getUnitPrice());
                    result.put("source", "经销商供货价");
                    result.put("policyNo", dealerPolicy.getPolicyNo());
                    return result;
                }
            }
            // 3. 等级价（按客户等级匹配）
            if (customer != null && StringUtils.isNotEmpty(customer.getCustomerLevel()))
            {
                MkPricePolicy levelPolicy = mkPricePolicyMapper.selectLevelPrice(customer.getCustomerLevel(), materialId);
                if (levelPolicy != null)
                {
                    result.put("unitPrice", levelPolicy.getUnitPrice());
                    result.put("source", "等级价");
                    result.put("policyNo", levelPolicy.getPolicyNo());
                    return result;
                }
            }
        }
        // 4. 无政策
        result.put("unitPrice", null);
        result.put("source", "");
        result.put("policyNo", null);
        return result;
    }

    @Override
    public MkPricePolicy selectType4ForSync(Long customerId, Long materialId)
    {
        return mkPricePolicyMapper.selectType4ForSync(customerId, materialId);
    }

    @Override
    public MkPricePolicy selectCustomerPolicyByMaterial(Long customerId, Long materialId)
    {
        return mkPricePolicyMapper.selectCustomerPolicyByMaterial(customerId, materialId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Long syncType4Price(Long customerId, Long materialId, java.math.BigDecimal unitPrice,
                               String priceLocked, String status, String delFlag, String operName)
    {
        if (customerId == null || materialId == null || unitPrice == null)
        {
            return null;
        }
        MkPricePolicy exist = mkPricePolicyMapper.selectType4ForSync(customerId, materialId);
        if (exist != null)
        {
            exist.setUnitPrice(unitPrice);
            exist.setPriceLocked(StringUtils.isEmpty(priceLocked) ? "0" : priceLocked);
            exist.setStatus(StringUtils.isEmpty(status) ? "0" : status);
            exist.setDelFlag(StringUtils.isEmpty(delFlag) ? "0" : delFlag);
            exist.setUpdateBy(operName);
            mkPricePolicyMapper.updateType4Policy(exist);
            return exist.getPolicyId();
        }
        MkPricePolicy p = new MkPricePolicy();
        p.setPolicyNo(mkNumberRuleService.generateNumber("mk_price_policy"));
        p.setPolicyName("客户商品价目价");
        p.setPriceType("4");
        p.setCustomerId(customerId);
        p.setMaterialId(materialId);
        p.setUnitPrice(unitPrice);
        p.setPriceLocked(StringUtils.isEmpty(priceLocked) ? "0" : priceLocked);
        p.setStatus(StringUtils.isEmpty(status) ? "0" : status);
        p.setDelFlag(StringUtils.isEmpty(delFlag) ? "0" : delFlag);
        p.setCreateBy(operName);
        p.setRemark("阶段2切流同步创建");
        mkPricePolicyMapper.insertType4Policy(p);
        return p.getPolicyId();
    }

    /**
     * 唯一性校验：一个客户（等级/经销层级）+ 一个商品只能维护一条价格政策
     */
    private void checkDuplicate(MkPricePolicy policy, Long excludeId)
    {
        MkPricePolicy exist = mkPricePolicyMapper.selectDuplicatePolicy(policy.getPriceType(), policy.getCustomerId(),
                policy.getCustomerLevel(), policy.getMaterialId(), excludeId);
        if (exist != null)
        {
            String target;
            if ("1".equals(policy.getPriceType()))
            {
                target = "该客户";
            }
            else if ("3".equals(policy.getPriceType()))
            {
                target = "该经销层级";
            }
            else
            {
                target = "该客户等级";
            }
            throw new ServiceException(target + "与商品已存在价格政策（编号 " + exist.getPolicyNo() + "），同一对象同一商品只能维护一条价格");
        }
    }

    private void validatePolicy(MkPricePolicy policy)
    {
        if (policy.getMaterialId() == null)
        {
            throw new ServiceException("商品不能为空");
        }
        if (policy.getUnitPrice() == null || policy.getUnitPrice().compareTo(java.math.BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("政策单价必须大于0");
        }
        if (policy.getStartDate() == null || policy.getEndDate() == null)
        {
            throw new ServiceException("生效/失效日期不能为空");
        }
        if (policy.getEndDate().before(policy.getStartDate()))
        {
            throw new ServiceException("失效日期不能早于生效日期");
        }
        if ("1".equals(policy.getPriceType()) && policy.getCustomerId() == null)
        {
            throw new ServiceException("客户专价必须指定客户");
        }
        if ("2".equals(policy.getPriceType()) && StringUtils.isEmpty(policy.getCustomerLevel()))
        {
            throw new ServiceException("等级价必须指定客户等级");
        }
        // 经销商供货价：customer_level 复用为经销层级（1一级 2二级）
        if ("3".equals(policy.getPriceType()) && StringUtils.isEmpty(policy.getCustomerLevel()))
        {
            throw new ServiceException("经销商供货价必须指定经销层级");
        }
        if (policy.getPriceType() == null || policy.getPriceType().isEmpty())
        {
            policy.setPriceType("1");
        }
    }
}
