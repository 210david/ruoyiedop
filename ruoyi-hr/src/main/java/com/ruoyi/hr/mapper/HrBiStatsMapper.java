package com.ruoyi.hr.mapper;

import java.math.BigDecimal;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 决策支持 BI 指标统计 Mapper（人力域）
 *
 * 指标口径（bi_metric_dict.caliber_desc）：
 * - HR_HEADCOUNT  时点存量：在职员工数（employee_status 0=试用期 1=在职）
 * - HR_LEAVE_RATE 当月：当月离职人数 / 期初在职人数（月初在职：已入职且未离职）
 * - HR_COST_RATIO 当月：当月人工成本（工资条应发合计）/ 当月完工入库产值
 *   （完工产值 = mms_work_order.finished_qty × wms_material.cost_price，跨表聚合与 BI 对账口径一致）
 *
 * @author ruoyi
 */
@Mapper
public interface HrBiStatsMapper
{
    @Select("SELECT COUNT(*) FROM biz_hr_employee WHERE del_flag = '0' " +
            "AND employee_status IN ('0', '1') " +
            "AND (entry_date IS NULL OR entry_date <= #{day}) " +
            "AND (leave_date IS NULL OR leave_date > #{day})")
    long countHeadcountAsOf(@Param("day") String day);

    @Select("SELECT COUNT(*) FROM biz_hr_employee WHERE del_flag = '0' " +
            "AND employee_status = '2' " +
            "AND leave_date >= #{monthStart} AND leave_date < #{nextMonthStart}")
    long countLeavers(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);

    @Select("SELECT COUNT(*) FROM biz_hr_employee WHERE del_flag = '0' " +
            "AND (entry_date IS NULL OR entry_date < #{monthStart}) " +
            "AND (leave_date IS NULL OR leave_date >= #{monthStart})")
    long countHeadcountAtMonthStart(@Param("monthStart") String monthStart);

    @Select("SELECT IFNULL(SUM(gross_salary), 0) FROM biz_hr_payslip " +
            "WHERE del_flag = '0' AND `year_month` = #{yearMonth}")
    BigDecimal sumLaborCost(@Param("yearMonth") String yearMonth);

    /**
     * 当月完工入库产值
     *
     * 工单计量单位为吨、物料成本价为元/袋，按标准 25kg/袋 折算（1 吨 = 40 袋）；
     * 物料计量单位本身为吨时直接取价。
     */
    @Select("SELECT IFNULL(SUM(wo.finished_qty * m.cost_price * " +
            "  CASE WHEN m.unit = '17' THEN 40 ELSE 1 END), 0) FROM mms_work_order wo " +
            "JOIN wms_material m ON m.material_id = wo.product_id " +
            "WHERE wo.del_flag = '0' AND wo.status IN ('3', '4') " +
            "AND wo.actual_finish >= #{monthStart} AND wo.actual_finish < #{nextMonthStart}")
    BigDecimal sumFinishedOutput(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);
}
