package com.ruoyi.mk.service.impl;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.ImportErrorUtils;
import com.ruoyi.mk.domain.MkCustomerPrice;
import com.ruoyi.mk.domain.MkPriceLog;
import com.ruoyi.mk.domain.MkPricePolicy;
import com.ruoyi.mk.mapper.MkCustomerPriceMapper;
import com.ruoyi.mk.mapper.MkCustomerCategoryMapper;
import com.ruoyi.mk.domain.MkCustomerCategory;
import com.ruoyi.mk.mapper.MkPriceLogMapper;
import com.ruoyi.mk.service.IMkCustomerPriceService;
import com.ruoyi.mk.service.IMkPricePolicyService;

/**
 * 客户商品价格 Service 实现
 *
 * @author ruoyi
 */
@Service
public class MkCustomerPriceServiceImpl implements IMkCustomerPriceService
{
    @Autowired
    private MkCustomerPriceMapper priceMapper;

    @Autowired
    private MkCustomerCategoryMapper customerCategoryMapper;

    /** 阶段2切流：统一取价与 type4 政策同步服务 */
    @Autowired
    private IMkPricePolicyService pricePolicyService;

    // ==================== 价格权限（按客户分类节点授权） ====================

    /** 当前用户是否管理员（不受价格授权限制） */
    private boolean isAdminUser()
    {
        com.ruoyi.common.core.domain.model.LoginUser lu = com.ruoyi.common.utils.SecurityUtils.getLoginUser();
        if (lu == null || lu.getUser() == null) { return false; }
        if (lu.getUser().isAdmin()) { return true; }
        com.ruoyi.common.core.domain.entity.SysRole adminRole = lu.getUser().getRoles().stream()
                .filter(r -> "admin".equals(r.getRoleKey())).findFirst().orElse(null);
        return adminRole != null;
    }

    /**
     * 当前用户的可见客户范围：
     * null = 管理员/未启用限制（全部可见）；
     * 非 null = 授权客户ID集合（可能为空 = 无任何授权，全部不可见）。
     * 授权粒度为客户分类节点（含全部子节点）。
     */
    private List<Long> currentAuthorizedCustomerIds()
    {
        if (isAdminUser()) { return null; }
        com.ruoyi.common.core.domain.model.LoginUser lu = com.ruoyi.common.utils.SecurityUtils.getLoginUser();
        if (lu == null || lu.getUser() == null || lu.getUser().getRoles() == null || lu.getUser().getRoles().isEmpty())
        {
            return new ArrayList<>();
        }
        java.util.Set<Long> authCatIds = new java.util.HashSet<>();
        for (com.ruoyi.common.core.domain.entity.SysRole role : lu.getUser().getRoles())
        {
            authCatIds.addAll(priceMapper.selectAuthCategoryIds(role.getRoleId()));
        }
        if (authCatIds.isEmpty()) { return new ArrayList<>(); }
        // 展开子节点：加载全部分类，从授权节点向下收集全部后代
        MkCustomerCategory all = new MkCustomerCategory();
        List<MkCustomerCategory> categories = customerCategoryMapper.selectCategoryList(all);
        java.util.Map<Long, List<Long>> childMap = new HashMap<>();
        for (MkCustomerCategory c : categories)
        {
            childMap.computeIfAbsent(c.getParentId() == null ? 0L : c.getParentId(), k -> new ArrayList<>()).add(c.getCategoryId());
        }
        java.util.Set<Long> expanded = new java.util.HashSet<>();
        java.util.Deque<Long> stack = new java.util.ArrayDeque<>(authCatIds);
        while (!stack.isEmpty())
        {
            Long cur = stack.pop();
            if (!expanded.add(cur)) { continue; }
            List<Long> children = childMap.get(cur);
            if (children != null) { stack.addAll(children); }
        }
        List<Long> customerIds = priceMapper.selectCustomerIdsByCategoryIds(new ArrayList<>(expanded));
        return customerIds;
    }

    @Override
    public List<Long> selectAuthCategoryIds(Long roleId)
    {
        return priceMapper.selectAuthCategoryIds(roleId);
    }

    @Override
    @Transactional
    public int saveAuth(Long roleId, List<Long> categoryIds, String operName)
    {
        if (roleId == null) { throw new ServiceException("角色不能为空"); }
        priceMapper.deleteAuthByRoleId(roleId);
        if (categoryIds == null || categoryIds.isEmpty()) { return 0; }
        return priceMapper.batchInsertAuth(roleId, categoryIds, operName);
    }

    @Override
    public List<MkCustomerPrice> selectPriceList(MkCustomerPrice price)
    {
        // 价格权限：非管理员仅可见授权客户的价目
        List<Long> customerIds = currentAuthorizedCustomerIds();
        if (customerIds != null)
        {
            if (customerIds.isEmpty())
            {
                price.getParams().put("priceNoCustomerScope", "1");
            }
            else
            {
                price.getParams().put("customerIds", customerIds);
            }
        }
        return priceMapper.selectPriceList(price);
    }

    @Override
    public MkCustomerPrice selectPriceById(Long priceId)
    {
        return priceMapper.selectPriceById(priceId);
    }

    @Override
    public int insertPrice(MkCustomerPrice price)
    {
        checkDuplicate(price);
        if (StringUtils.isEmpty(price.getStatus()))
        {
            price.setStatus("0");
        }
        if (StringUtils.isEmpty(price.getPriceLocked()))
        {
            price.setPriceLocked("0");
        }
        int rows = priceMapper.insertPrice(price);
        // 阶段2切流：同步新增 type4 政策
        Long policyId = pricePolicyService.syncType4Price(price.getCustomerId(), price.getMaterialId(),
                price.getDefaultPrice(), price.getPriceLocked(), price.getStatus(), "0", price.getCreateBy());
        logChange(price.getCustomerId(), price.getMaterialId(), null, price.getDefaultPrice(), "manual", null,
                  price.getCreateBy(), policyId != null ? policyId : price.getPriceId());
        return rows;
    }

    @Override
    public int updatePrice(MkCustomerPrice price)
    {
        MkCustomerPrice old = priceMapper.selectPriceById(price.getPriceId());
        if (old == null)
        {
            throw new ServiceException("价格记录不存在");
        }
        int rows = priceMapper.updatePrice(price);
        // 阶段2切流：同步 type4 政策（字段缺省时沿用旧值）
        Long cid = price.getCustomerId() != null ? price.getCustomerId() : old.getCustomerId();
        Long mid = price.getMaterialId() != null ? price.getMaterialId() : old.getMaterialId();
        BigDecimal np = price.getDefaultPrice() != null ? price.getDefaultPrice() : old.getDefaultPrice();
        String lock = StringUtils.isEmpty(price.getPriceLocked()) ? old.getPriceLocked() : price.getPriceLocked();
        String st = StringUtils.isEmpty(price.getStatus()) ? old.getStatus() : price.getStatus();
        Long policyId = pricePolicyService.syncType4Price(cid, mid, np, lock, st, "0", price.getUpdateBy());
        if (price.getDefaultPrice() != null && old.getDefaultPrice() != null
                && price.getDefaultPrice().compareTo(old.getDefaultPrice()) != 0)
        {
            logChange(old.getCustomerId(), old.getMaterialId(), old.getDefaultPrice(), price.getDefaultPrice(), "manual", null,
                      price.getUpdateBy(), policyId != null ? policyId : price.getPriceId());
        }
        return rows;
    }

    @Override
    public int deletePriceByIds(Long[] priceIds)
    {
        // 阶段2切流：同步删除/停用 type4 政策（政策表 del_flag：0存在 1删除；旧表：2删除）
        for (Long priceId : priceIds)
        {
            MkCustomerPrice p = priceMapper.selectPriceById(priceId);
            if (p != null)
            {
                pricePolicyService.syncType4Price(p.getCustomerId(), p.getMaterialId(), p.getDefaultPrice(),
                        p.getPriceLocked(), p.getStatus(), "1", com.ruoyi.common.utils.SecurityUtils.getUsername());
            }
        }
        return priceMapper.deletePriceByIds(priceIds);
    }

    @Override
    @Transactional
    public int batchSave(Long customerId, List<MkCustomerPrice> prices, String operName)
    {
        if (customerId == null || prices == null || prices.isEmpty())
        {
            throw new ServiceException("客户与价格数据不能为空");
        }
        int count = 0;
        for (MkCustomerPrice p : prices)
        {
            if (p.getMaterialId() == null || p.getDefaultPrice() == null)
            {
                continue;
            }
            // 一客一商品唯一校验：已存在客户专价政策时不允许再维护客户价目价
            MkPricePolicy existPolicy = pricePolicyService.selectCustomerPolicyByMaterial(customerId, p.getMaterialId());
            if (existPolicy != null)
            {
                throw new ServiceException("该客户与商品已存在客户专价政策（编号 " + existPolicy.getPolicyNo() + "），同一商品只能维护一条价格，请先处理政策");
            }
            MkCustomerPrice upsert = new MkCustomerPrice();
            upsert.setCustomerId(customerId);
            upsert.setMaterialId(p.getMaterialId());
            upsert.setDefaultPrice(p.getDefaultPrice());
            upsert.setEffectiveDate(p.getEffectiveDate());
            upsert.setPriceLocked(StringUtils.isEmpty(p.getPriceLocked()) ? "0" : p.getPriceLocked());
            upsert.setRemark(p.getRemark());
            upsert.setCreateBy(operName);
            // 记录旧价用于变更日志（方案5.3：原价→新价轨迹）
            MkCustomerPrice old = priceMapper.selectByCustomerAndMaterial(customerId, p.getMaterialId());
            priceMapper.upsertPrice(upsert);
            pricePolicyService.syncType4Price(customerId, p.getMaterialId(), p.getDefaultPrice(),
                    upsert.getPriceLocked(), "0", "0", operName);
            logChange(customerId, p.getMaterialId(),
                    old != null ? old.getDefaultPrice() : null, p.getDefaultPrice(), "manual", null, operName,
                    old != null ? old.getPriceId() : null);
            count++;
        }
        return count;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public com.ruoyi.common.core.domain.AjaxResult importPrices(List<MkCustomerPrice> priceList, String operName)
    {
        if (priceList == null || priceList.isEmpty())
        {
            throw new ServiceException("导入价格数据不能为空！");
        }
        int successNum = 0;
        int failureNum = 0;
        List<Map<String, Object>> successList = new ArrayList<>();
        List<Map<String, Object>> failureList = new ArrayList<>();
        for (MkCustomerPrice row : priceList)
        {
            Map<String, Object> item = new HashMap<>();
            item.put("customerName", row.getCustomerName());
            item.put("materialCode", row.getMaterialCode());
            item.put("defaultPrice", row.getDefaultPrice());
            try
            {
                if (StringUtils.isEmpty(row.getCustomerName()))
                {
                    throw new ServiceException("客户名称不能为空");
                }
                if (StringUtils.isEmpty(row.getMaterialCode()))
                {
                    throw new ServiceException("商品编码不能为空");
                }
                if (row.getDefaultPrice() == null)
                {
                    throw new ServiceException("默认单价不能为空");
                }
                Long customerId = priceMapper.selectCustomerIdByName(row.getCustomerName().trim());
                if (customerId == null)
                {
                    throw new ServiceException("客户不存在：" + row.getCustomerName());
                }
                Long materialId = priceMapper.selectMaterialIdByCode(row.getMaterialCode().trim());
                if (materialId == null)
                {
                    throw new ServiceException("商品不存在（编号）：" + row.getMaterialCode());
                }
                // 一客一商品唯一校验：已存在客户专价政策时不允许再导入，避免同一客户商品出现两个价格
                MkPricePolicy existPolicy = pricePolicyService.selectCustomerPolicyByMaterial(customerId, materialId);
                if (existPolicy != null)
                {
                    throw new ServiceException("该客户与商品已存在客户专价政策（编号 " + existPolicy.getPolicyNo() + "），同一商品只能维护一条价格，请先处理政策后再导入");
                }
                // 价格锁定列兼容："1" / "锁定" 均视为锁定
                String locked = "0";
                if ("1".equals(row.getPriceLocked()) || "锁定".equals(row.getPriceLocked()))
                {
                    locked = "1";
                }
                MkCustomerPrice upsert = new MkCustomerPrice();
                upsert.setCustomerId(customerId);
                upsert.setMaterialId(materialId);
                upsert.setDefaultPrice(row.getDefaultPrice());
                upsert.setEffectiveDate(row.getEffectiveDate());
                upsert.setPriceLocked(locked);
                upsert.setRemark(row.getRemark());
                upsert.setCreateBy(operName);
                priceMapper.upsertPrice(upsert);
                // 阶段2切流：同步 type4 政策
                pricePolicyService.syncType4Price(customerId, materialId, row.getDefaultPrice(), locked, "0", "0", operName);
                // 记录导入变更日志（oldPrice 未知，仅记新价）
                MkPriceLog log = new MkPriceLog();
                log.setCustomerId(customerId);
                log.setMaterialId(materialId);
                log.setOldPrice(null);
                log.setNewPrice(row.getDefaultPrice());
                log.setChangeType("import");
                log.setCreateBy(operName);
                priceLogMapper.insertPriceLog(log);

                successNum++;
                item.put("result", "导入成功");
                successList.add(item);
            }
            catch (Exception e)
            {
                failureNum++;
                Map<String, Object> failItem = new LinkedHashMap<>();
                failItem.put("errorReason", ImportErrorUtils.friendly(e));
                failItem.put("customerName", row.getCustomerName());
                failItem.put("materialCode", row.getMaterialCode());
                failItem.put("defaultPrice", row.getDefaultPrice());
                failureList.add(failItem);
            }
        }
        com.ruoyi.common.core.domain.AjaxResult ajax = com.ruoyi.common.core.domain.AjaxResult.success();
        ajax.put("successNum", successNum);
        ajax.put("failureNum", failureNum);
        ajax.put("successList", successList);
        ajax.put("failureList", failureList);
        return ajax;
    }

    @Override
    public BigDecimal getDefaultPrice(Long customerId, Long materialId)
    {
        // 价格权限：未授权客户取价直接不可见（返回 null）
        List<Long> customerIds = currentAuthorizedCustomerIds();
        if (customerIds != null && !customerIds.contains(customerId))
        {
            return null;
        }
        // 阶段2切流：统一走价格政策取价口（type4 客户商品价目价最高优先级）
        // 旧表 mk_customer_price 保留只读观察，已不再作为取价来源
        Map<String, Object> applied = pricePolicyService.applyPrice(customerId, materialId);
        BigDecimal price = applied == null ? null : (BigDecimal) applied.get("unitPrice");
        if (price != null)
        {
            return price;
        }
        // 兜底：无任何政策命中时，回退商品档案默认售价（与原逻辑一致）
        return priceMapper.selectMaterialSalePrice(materialId);
    }

    @Override
    @Transactional
    public boolean writebackPrice(Long customerId, Long materialId, BigDecimal newPrice, String orderNo, String operName)
    {
        if (customerId == null || materialId == null || newPrice == null)
        {
            return false;
        }
        // 政策保护：已删除的政策不回写复活；已锁定的政策不改价、不解锁
        MkPricePolicy policy = pricePolicyService.selectType4ForSync(customerId, materialId);
        if (policy != null && ("1".equals(policy.getDelFlag()) || "1".equals(policy.getPriceLocked())))
        {
            return false;
        }
        MkCustomerPrice p = priceMapper.selectByCustomerAndMaterial(customerId, materialId);
        if (p == null)
        {
            // 无记录则新建默认价（旧表镜像 + type4 政策）
            MkCustomerPrice np = new MkCustomerPrice();
            np.setCustomerId(customerId);
            np.setMaterialId(materialId);
            np.setDefaultPrice(newPrice);
            np.setStatus("0");
            np.setPriceLocked("0");
            np.setCreateBy(operName);
            priceMapper.insertPrice(np);
            Long policyId = pricePolicyService.syncType4Price(customerId, materialId, newPrice, "0", "0", "0", operName);
            logChange(customerId, materialId, null, newPrice, "order_writeback", orderNo, operName,
                      policyId != null ? policyId : np.getPriceId());
            return true;
        }
        if ("1".equals(p.getPriceLocked()))
        {
            // 价格锁定：不回写
            return false;
        }
        boolean samePrice = p.getDefaultPrice() != null && p.getDefaultPrice().compareTo(newPrice) == 0;
        // 旧表价格未变且政策已存在时无需处理；政策缺失时仍需补建（避免历史镜像数据导致政策漏同步）
        if (samePrice && policy != null)
        {
            return false;
        }
        BigDecimal oldPrice = p.getDefaultPrice();
        if (!samePrice)
        {
            priceMapper.updateDefaultPrice(p.getPriceId(), newPrice, operName);
        }
        // 阶段2切流：同步回写 type4 政策，保证下次取价拿到新价
        Long policyId = pricePolicyService.syncType4Price(customerId, materialId, newPrice,
                p.getPriceLocked(), p.getStatus(), "0", operName);
        logChange(customerId, materialId, oldPrice, newPrice, "order_writeback", orderNo, operName,
                  policyId != null ? policyId : p.getPriceId());
        return true;
    }

    private void checkDuplicate(MkCustomerPrice price)
    {
        if (price.getCustomerId() != null && price.getMaterialId() != null)
        {
            MkCustomerPrice exist = priceMapper.selectByCustomerAndMaterial(price.getCustomerId(), price.getMaterialId());
            if (exist != null)
            {
                throw new ServiceException("该客户与商品的默认价已存在，请直接修改原记录");
            }
        }
    }

    private void logChange(Long customerId, Long materialId, BigDecimal oldPrice, BigDecimal newPrice,
                           String changeType, String orderNo, String operName, Long priceId)
    {
        if (oldPrice != null && newPrice != null && oldPrice.compareTo(newPrice) == 0)
        {
            return;
        }
        MkPriceLog log = new MkPriceLog();
        log.setPriceId(priceId);
        log.setCustomerId(customerId);
        log.setMaterialId(materialId);
        log.setOldPrice(oldPrice);
        log.setNewPrice(newPrice);
        log.setChangeType(changeType);
        log.setOrderNo(orderNo);
        log.setCreateBy(operName);
        priceLogMapper.insertPriceLog(log);
    }

    @Autowired
    private MkPriceLogMapper priceLogMapper;
}
