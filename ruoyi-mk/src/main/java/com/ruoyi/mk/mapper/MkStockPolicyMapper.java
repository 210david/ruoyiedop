package com.ruoyi.mk.mapper;

import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 库存政策查询 Mapper：读取仓库级负库存策略。
 *
 * <p>返回 null 表示该仓库未单独配置，跟随全局参数 wms.stock.allowNegative。</p>
 *
 * @author ruoyi
 */
public interface MkStockPolicyMapper
{
    /**
     * 查询仓库级负库存策略（1=允许，0=不允许，null/空=跟随全局）
     */
    @Select("SELECT allow_negative FROM wms_warehouse WHERE warehouse_id = #{warehouseId} LIMIT 1")
    String selectWarehouseAllowNegative(@Param("warehouseId") Long warehouseId);
}
