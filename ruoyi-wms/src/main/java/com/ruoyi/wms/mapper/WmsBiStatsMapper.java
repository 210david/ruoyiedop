package com.ruoyi.wms.mapper;

import java.math.BigDecimal;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 决策支持 BI 指标统计 Mapper（仓储域）
 *
 * 指标口径（bi_metric_dict.caliber_desc）：
 * - WMS_ALERT_CNT 时点存量：低库存 + 超储 + 临期 + 过期预警数量合计
 * - WMS_SLOW_AMT  时点存量：90 天无出库物料的库存金额（qty × cost_price）
 * - WMS_TURNOVER  当月：当月出库成本 / 库存金额（出库按 actual_qty × cost_price 取价）
 *
 * 库存类时点指标按当前库存重建，历史日期沿用当前值（近似口径，库存无时点镜像表）
 *
 * @author ruoyi
 */
@Mapper
public interface WmsBiStatsMapper
{
    @Select("SELECT COUNT(*) FROM wms_material m WHERE m.del_flag = '0' " +
            "AND (SELECT IFNULL(SUM(i.qty), 0) FROM wms_inventory i " +
            "     WHERE i.material_id = m.material_id AND i.del_flag = '0') < m.safety_stock_min")
    long countLowStock();

    @Select("SELECT COUNT(*) FROM wms_material m WHERE m.del_flag = '0' " +
            "AND (SELECT IFNULL(SUM(i.qty), 0) FROM wms_inventory i " +
            "     WHERE i.material_id = m.material_id AND i.del_flag = '0') > m.safety_stock_max")
    long countOverStock();

    @Select("SELECT COUNT(*) FROM wms_inventory i JOIN wms_material m ON m.material_id = i.material_id " +
            "WHERE i.del_flag = '0' AND i.qty > 0 AND i.expiry_date IS NOT NULL AND m.is_expiry_manage = '1' " +
            "AND i.expiry_date >= CURDATE() " +
            "AND i.expiry_date <= DATE_ADD(CURDATE(), INTERVAL IFNULL(m.expiry_alert_days, 30) DAY)")
    long countNearExpiry();

    @Select("SELECT COUNT(*) FROM wms_inventory i JOIN wms_material m ON m.material_id = i.material_id " +
            "WHERE i.del_flag = '0' AND i.qty > 0 AND i.expiry_date IS NOT NULL AND m.is_expiry_manage = '1' " +
            "AND i.expiry_date < CURDATE()")
    long countExpired();

    @Select("SELECT IFNULL(SUM(i.qty * m.cost_price), 0) FROM wms_inventory i " +
            "JOIN wms_material m ON m.material_id = i.material_id " +
            "WHERE i.del_flag = '0' AND i.qty > 0 AND m.cost_price IS NOT NULL " +
            "AND NOT EXISTS (SELECT 1 FROM wms_outbound_order o " +
            "  JOIN wms_outbound_order_detail d ON d.order_id = o.order_id AND d.del_flag = '0' " +
            "  WHERE d.material_id = m.material_id AND o.del_flag = '0' " +
            "  AND o.outbound_date >= DATE_SUB(#{asOf}, INTERVAL 90 DAY))")
    BigDecimal sumSlowMovingAmount(@Param("asOf") String asOf);

    @Select("SELECT IFNULL(SUM(i.qty * m.cost_price), 0) FROM wms_inventory i " +
            "JOIN wms_material m ON m.material_id = i.material_id " +
            "WHERE i.del_flag = '0' AND i.qty > 0 AND m.cost_price IS NOT NULL")
    BigDecimal sumInventoryAmount();

    @Select("SELECT IFNULL(SUM(d.actual_qty * m.cost_price), 0) FROM wms_outbound_order o " +
            "JOIN wms_outbound_order_detail d ON d.order_id = o.order_id AND d.del_flag = '0' " +
            "JOIN wms_material m ON m.material_id = d.material_id " +
            "WHERE o.del_flag = '0' AND o.status = '3' " +
            "AND o.outbound_date >= #{monthStart} AND o.outbound_date < #{nextMonthStart}")
    BigDecimal sumOutboundCost(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);
}
