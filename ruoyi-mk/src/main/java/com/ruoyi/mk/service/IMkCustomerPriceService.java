package com.ruoyi.mk.service;

import java.math.BigDecimal;
import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.mk.domain.MkCustomerPrice;

/**
 * 客户商品价格 Service 接口
 *
 * @author ruoyi
 */
public interface IMkCustomerPriceService
{
    public List<MkCustomerPrice> selectPriceList(MkCustomerPrice price);

    public MkCustomerPrice selectPriceById(Long priceId);

    public int insertPrice(MkCustomerPrice price);

    public int updatePrice(MkCustomerPrice price);

    public int deletePriceByIds(Long[] priceIds);

    /** 批量保存某客户的一批商品价格（存在则更新） */
    public int batchSave(Long customerId, List<MkCustomerPrice> prices, String operName);

    /**
     * 方案B取价：客户+商品查默认价，查不到返回 null（由调用方回退标准参考价）
     */
    public BigDecimal getDefaultPrice(Long customerId, Long materialId);

    /**
     * 方案B回写：单据改价后回写默认价（价格锁定时不回写；记录变更日志）
     * @return 是否实际回写
     */
    public boolean writebackPrice(Long customerId, Long materialId, BigDecimal newPrice, String orderNo, String operName);

    /**
     * Excel 导入客户商品价格（客户名称 + 商品编码 + 默认价），存在则更新
     * @return AjaxResult（含 successList / failureList 明细）
     */
    public AjaxResult importPrices(List<MkCustomerPrice> priceList, String operName);

    /** 查角色已授权的客户分类节点ID */
    public List<Long> selectAuthCategoryIds(Long roleId);

    /** 保存角色的价格授权（客户分类节点，全量覆盖） */
    public int saveAuth(Long roleId, List<Long> categoryIds, String operName);
}
