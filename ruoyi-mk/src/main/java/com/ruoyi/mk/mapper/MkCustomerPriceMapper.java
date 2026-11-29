package com.ruoyi.mk.mapper;

import java.math.BigDecimal;
import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.mk.domain.MkCustomerPrice;

/**
 * 客户商品价格 Mapper
 *
 * @author ruoyi
 */
public interface MkCustomerPriceMapper
{
    public List<MkCustomerPrice> selectPriceList(MkCustomerPrice price);

    public MkCustomerPrice selectPriceById(Long priceId);

    /** 按客户+商品查价格记录 */
    public MkCustomerPrice selectByCustomerAndMaterial(@Param("customerId") Long customerId, @Param("materialId") Long materialId);

    public int insertPrice(MkCustomerPrice price);

    public int updatePrice(MkCustomerPrice price);

    /** 仅回写默认价（不动锁定/状态等） */
    public int updateDefaultPrice(@Param("priceId") Long priceId, @Param("defaultPrice") BigDecimal defaultPrice, @Param("updateBy") String updateBy);

    /** 按客户+商品同步价格锁定（价格政策页锁定开关） */
    public int updatePriceLockByCustomerMaterial(@Param("customerId") Long customerId, @Param("materialId") Long materialId, @Param("priceLocked") String priceLocked, @Param("updateBy") String updateBy);

    public int deletePriceByIds(@Param("priceIds") Long[] priceIds);

    /** 批量保存（按客户导入/整单维护）：存在则更新，不存在则插入 */
    public int upsertPrice(MkCustomerPrice price);

    /** 按客户名称精确查客户ID（价格导入用） */
    public Long selectCustomerIdByName(@Param("customerName") String customerName);

    /** 按商品编码查商品ID（价格导入用） */
    public Long selectMaterialIdByCode(@Param("materialCode") String materialCode);

    /** 查商品默认售价（开单取价兜底：客户专属价缺省时回退） */
    public BigDecimal selectMaterialSalePrice(@Param("materialId") Long materialId);

    /** 查角色已授权的客户分类节点ID（价格权限） */
    public List<Long> selectAuthCategoryIds(@Param("roleId") Long roleId);

    /** 删除角色的全部价格授权 */
    public int deleteAuthByRoleId(@Param("roleId") Long roleId);

    /** 批量插入角色的价格授权 */
    public int batchInsertAuth(@Param("roleId") Long roleId, @Param("categoryIds") List<Long> categoryIds, @Param("createBy") String createBy);

    /** 按客户分类节点集合（含子节点，调用方已展开）查客户ID集合 */
    public List<Long> selectCustomerIdsByCategoryIds(@Param("categoryIds") List<Long> categoryIds);
}
