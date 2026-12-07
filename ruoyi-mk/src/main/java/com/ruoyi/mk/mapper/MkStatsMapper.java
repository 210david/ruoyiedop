package com.ruoyi.mk.mapper;

import java.math.BigDecimal;
import java.util.Date;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 营销决策支持统计 Mapper（供 MkStatsProvider 使用）
 *
 * 口径对应 bi_metric_dict：MK_SIG_AMT / MK_RCPT_AMT / MK_WIN_RATE / MK_LEAD_CVR / OTC_CYCLE。
 *
 * @author ruoyi
 */
public interface MkStatsMapper
{
    /**
     * 当月生效合同金额合计（MK_SIG_AMT）：生效状态（2=已生效）合同，
     * 生效日期落在 [monthStart, dayEnd) 区间
     */
    BigDecimal selectSigAmount(@Param("monthStart") Date monthStart, @Param("dayEnd") Date dayEnd);

    /**
     * 当月回款合计（MK_RCPT_AMT）：mk_payment_plan 实际回款金额，
     * 实际回款日期落在 [monthStart, dayEnd) 区间
     */
    BigDecimal selectReceiptAmount(@Param("monthStart") Date monthStart, @Param("dayEnd") Date dayEnd);

    /**
     * 商机赢单率（MK_WIN_RATE）：{win: 赢单数, closed: 关闭数（赢单+输单）}
     */
    Map<String, Object> selectOppWinCount();

    /**
     * 线索转化率（MK_LEAD_CVR）：{converted: 已转化数, total: 有效线索总数（不含已无效）}
     */
    Map<String, Object> selectLeadConvertCount();

    /**
     * 现金周期（OTC_CYCLE）：已全额回清合同 签订→最后回款 的平均天数，
     * 回款截止 dayEnd（含历史回款），未回清合同不纳入
     */
    BigDecimal selectOtcCycleAvg(@Param("dayEnd") Date dayEnd);
}
