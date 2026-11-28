package com.ruoyi.mk.mapper;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 决策支持 BI 指标统计 Mapper（营销域）
 *
 * 指标口径（bi_metric_dict.caliber_desc）：
 * - MK_LEAD_CVR  全量累计：成交线索 / 线索总数（lead_status=4 已转化）
 * - MK_WIN_RATE  全量累计：赢单 / (赢单+输单)（opportunity_status 1=已赢单 2=已输单）
 * - MK_SIG_AMT   当月：已生效合同金额合计（contract_status 2=已生效 3=已过期，按签订日期归月）
 * - MK_RCPT_AMT  当月：实际回款金额合计（actual_date 归月）
 * - OTC_CYCLE    当月：合同签订到全额回清平均天数（全部账期已回清且最后回款日在当月）
 *
 * @author ruoyi
 */
@Mapper
public interface MkStatsMapper
{
    /** 全量累计，无日期过滤（指标口径：取建库至今全部线索） */
    @Select("SELECT COUNT(*) FROM mk_lead WHERE del_flag = '0'")
    long countLeads();

    @Select("SELECT COUNT(*) FROM mk_lead WHERE del_flag = '0' AND lead_status = '4'")
    long countConvertedLeads();

    @Select("SELECT COUNT(*) FROM mk_opportunity WHERE del_flag = '0' AND opportunity_status = '1'")
    long countOppWon();

    @Select("SELECT COUNT(*) FROM mk_opportunity WHERE del_flag = '0' AND opportunity_status = '2'")
    long countOppLost();

    @Select("SELECT IFNULL(SUM(contract_amount), 0) FROM mk_contract WHERE del_flag = '0' " +
            "AND contract_status IN ('2', '3') AND sign_date >= #{monthStart} AND sign_date < #{nextMonthStart}")
    BigDecimal sumSignedAmount(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);

    @Select("SELECT IFNULL(SUM(actual_amount), 0) FROM mk_payment_plan " +
            "WHERE actual_amount IS NOT NULL AND actual_date >= #{monthStart} AND actual_date < #{nextMonthStart}")
    BigDecimal sumReceivedAmount(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);

    @Select("SELECT AVG(t.days) FROM ( " +
            "  SELECT DATEDIFF(MAX(p.actual_date), c.sign_date) AS days " +
            "  FROM mk_contract c " +
            "  JOIN mk_payment_plan p ON p.contract_id = c.contract_id AND p.payment_status = '2' " +
            "  WHERE c.del_flag = '0' " +
            "    AND NOT EXISTS (SELECT 1 FROM mk_payment_plan p2 WHERE p2.contract_id = c.contract_id AND p2.payment_status <> '2') " +
            "  GROUP BY c.contract_id, c.sign_date " +
            "  HAVING MAX(p.actual_date) >= #{monthStart} AND MAX(p.actual_date) < #{nextMonthStart} " +
            ") t")
    BigDecimal avgOtcCycle(@Param("monthStart") String monthStart, @Param("nextMonthStart") String nextMonthStart);
}
