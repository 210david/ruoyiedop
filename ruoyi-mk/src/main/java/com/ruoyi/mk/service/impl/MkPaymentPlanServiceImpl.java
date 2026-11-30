package com.ruoyi.mk.service.impl;

import java.math.BigDecimal;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.mk.domain.MkPaymentPlan;
import com.ruoyi.mk.domain.MkPaymentRecord;
import com.ruoyi.mk.mapper.MkPaymentPlanMapper;
import com.ruoyi.mk.mapper.MkPaymentRecordMapper;
import com.ruoyi.mk.service.IMkPaymentPlanService;

/**
 * 回款计划 Service实现
 *
 * @author ruoyi
 */
@Service
public class MkPaymentPlanServiceImpl implements IMkPaymentPlanService
{
    @Autowired
    private MkPaymentPlanMapper mkPaymentPlanMapper;

    @Autowired
    private MkPaymentRecordMapper mkPaymentRecordMapper;

    @Override
    public List<MkPaymentPlan> selectPaymentPlanList(MkPaymentPlan paymentPlan)
    {
        List<MkPaymentPlan> list = mkPaymentPlanMapper.selectPaymentPlanList(paymentPlan);
        // 为每个计划补充回款记录列表
        for (MkPaymentPlan plan : list)
        {
            plan.setRecordList(mkPaymentRecordMapper.selectPaymentRecordByPlanId(plan.getPlanId()));
        }
        return list;
    }

    @Override
    public MkPaymentPlan selectPaymentPlanById(Long planId)
    {
        MkPaymentPlan plan = mkPaymentPlanMapper.selectPaymentPlanById(planId);
        if (plan != null)
        {
            java.util.List<MkPaymentRecord> records = mkPaymentRecordMapper.selectPaymentRecordByPlanId(planId);
            if (records == null)
            {
                records = new java.util.ArrayList<>();
            }
            if (plan.getOrderId() != null)
            {
                // 退货退款信息：聚合退货单已退金额，并把退款作为负值记录并入收款记录
                BigDecimal returnRefunded = BigDecimal.ZERO;
                java.util.Date returnDate = null;
                for (Map<String, Object> row : mkPaymentPlanMapper.selectReturnRefundRecords(plan.getOrderId()))
                {
                    returnRefunded = returnRefunded.add(toAmount(row.get("amount")));
                    java.util.Date d = toDate(row.get("refundDate"));
                    if (d != null && (returnDate == null || d.after(returnDate)))
                    {
                        returnDate = d;
                    }
                    records.add(buildRefundRecord(plan, row, "return"));
                }
                plan.setReturnRefundedAmount(returnRefunded);
                plan.setReturnRefundDate(returnDate);

                // 换货退款信息：聚合换货单已退金额，同样以负值记录并入收款记录
                BigDecimal exchangeRefunded = BigDecimal.ZERO;
                java.util.Date exchangeDate = null;
                for (Map<String, Object> row : mkPaymentPlanMapper.selectExchangeRefundRecords(plan.getOrderId()))
                {
                    exchangeRefunded = exchangeRefunded.add(toAmount(row.get("amount")));
                    java.util.Date d = toDate(row.get("refundDate"));
                    if (d != null && (exchangeDate == null || d.after(exchangeDate)))
                    {
                        exchangeDate = d;
                    }
                    records.add(buildRefundRecord(plan, row, "exchange"));
                }
                plan.setExchangeRefundedAmount(exchangeRefunded);
                plan.setExchangeRefundDate(exchangeDate);
            }
            // 收付款记录按日期倒序
            records.sort((a, b) -> {
                java.util.Date d1 = a.getPaymentDate();
                java.util.Date d2 = b.getPaymentDate();
                if (d1 == null && d2 == null)
                {
                    return 0;
                }
                if (d1 == null)
                {
                    return 1;
                }
                if (d2 == null)
                {
                    return -1;
                }
                return d2.compareTo(d1);
            });
            plan.setRecordList(records);
        }
        return plan;
    }

    /** 退货/换货退款转为收款记录中的负值记录（仅展示，不落库、不计入实收） */
    private MkPaymentRecord buildRefundRecord(MkPaymentPlan plan, Map<String, Object> row, String type)
    {
        MkPaymentRecord record = new MkPaymentRecord();
        record.setPlanId(plan.getPlanId());
        record.setContractId(plan.getContractId());
        record.setCustomerId(plan.getCustomerId());
        record.setThisAmount(toAmount(row.get("amount")).negate());
        record.setPaymentDate(toDate(row.get("refundDate")));
        record.setConfirmStatus("1");
        if (row.get("refundBy") != null)
        {
            record.setConfirmBy(String.valueOf(row.get("refundBy")));
        }
        record.setRemark(("return".equals(type) ? "退货退款（退货单：" : "换货退款（换货单：")
                + String.valueOf(row.get("billNo")) + "）");
        return record;
    }

    private BigDecimal toAmount(Object value)
    {
        return value != null ? new BigDecimal(String.valueOf(value)) : BigDecimal.ZERO;
    }

    private java.util.Date toDate(Object value)
    {
        return value instanceof java.util.Date ? (java.util.Date) value : null;
    }

    @Override
    public int insertPaymentPlan(MkPaymentPlan paymentPlan)
    {
        if (paymentPlan.getOrderId() != null)
        {
            if (mkPaymentPlanMapper.countPaymentPlanByOrderId(paymentPlan.getOrderId()) > 0)
            {
                throw new ServiceException("该订单已存在收款计划，请勿重复创建");
            }
            MkPaymentPlan order = mkPaymentPlanMapper.selectOrderOptionById(paymentPlan.getOrderId());
            if (order == null)
            {
                throw new ServiceException("订单不存在或已删除");
            }
            paymentPlan.setCustomerId(order.getCustomerId());
            paymentPlan.setOrderNo(order.getOrderNo());
            paymentPlan.setOrderAmount(order.getOrderAmount());
            paymentPlan.setPlanAmount(order.getOrderAmount());
            paymentPlan.setReturnAmount(order.getReturnAmount() != null ? order.getReturnAmount() : BigDecimal.ZERO);
        }
        if (paymentPlan.getPlanAmount() == null)
        {
            paymentPlan.setPlanAmount(BigDecimal.ZERO);
        }
        if (paymentPlan.getReceivableAmount() == null)
        {
            paymentPlan.setReceivableAmount(paymentPlan.getPlanAmount());
        }
        if (paymentPlan.getReturnAmount() == null)
        {
            paymentPlan.setReturnAmount(BigDecimal.ZERO);
        }
        if (paymentPlan.getExchangeDiffAmount() == null)
        {
            paymentPlan.setExchangeDiffAmount(BigDecimal.ZERO);
        }
        if (paymentPlan.getPeriodNo() == null)
        {
            paymentPlan.setPeriodNo(1);
        }
        if (paymentPlan.getPaymentStatus() == null)
        {
            BigDecimal expected = paymentPlan.getReceivableAmount()
                    .add(paymentPlan.getExchangeDiffAmount())
                    .subtract(paymentPlan.getReturnAmount());
            paymentPlan.setPaymentStatus(expected.compareTo(BigDecimal.ZERO) <= 0 ? "1" : "0");
        }
        if (paymentPlan.getActualAmount() == null)
        {
            paymentPlan.setActualAmount(BigDecimal.ZERO);
        }
        if (paymentPlan.getOverdueFlag() == null)
        {
            paymentPlan.setOverdueFlag("0");
        }
        return mkPaymentPlanMapper.insertPaymentPlan(paymentPlan);
    }

    @Override
    public int updatePaymentPlan(MkPaymentPlan paymentPlan)
    {
        return mkPaymentPlanMapper.updatePaymentPlan(paymentPlan);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePaymentPlanByIds(Long[] planIds)
    {
        // 删除关联的回款记录
        for (Long planId : planIds)
        {
            mkPaymentRecordMapper.deletePaymentRecordByPlanId(planId);
        }
        return mkPaymentPlanMapper.deletePaymentPlanByIds(planIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int checkOverduePayments()
    {
        List<MkPaymentPlan> overdueList = mkPaymentPlanMapper.selectOverduePaymentPlans();
        int count = 0;
        for (MkPaymentPlan plan : overdueList)
        {
            // 只标记逾期标志，不修改回款状态（回款状态仅由回款金额决定）
            plan.setOverdueFlag("1");
            mkPaymentPlanMapper.updatePaymentPlan(plan);
            count++;
        }
        return count;
    }

    @Override
    public Map<String, Object> selectPaymentStatistics()
    {
        Map<String, Object> result = new HashMap<>();
        // 总计划回款金额
        MkPaymentPlan queryAll = new MkPaymentPlan();
        List<MkPaymentPlan> allPlans = mkPaymentPlanMapper.selectPaymentPlanList(queryAll);

        BigDecimal totalPlanAmount = BigDecimal.ZERO;
        BigDecimal totalNetReceivable = BigDecimal.ZERO;
        BigDecimal totalActualAmount = BigDecimal.ZERO;
        BigDecimal totalPendingAmount = BigDecimal.ZERO;
        BigDecimal totalOverdueAmount = BigDecimal.ZERO;
        int totalCount = allPlans.size();
        int paidCount = 0;
        int pendingCount = 0;
        int overdueCount = 0;
        int partialCount = 0;

        for (MkPaymentPlan plan : allPlans)
        {
            totalPlanAmount = totalPlanAmount.add(plan.getNetReceivableAmount() != null ? plan.getNetReceivableAmount() : (plan.getReceivableAmount() != null ? plan.getReceivableAmount() : BigDecimal.ZERO));
            BigDecimal actual = plan.getActualAmount() != null ? plan.getActualAmount() : BigDecimal.ZERO;
            totalActualAmount = totalActualAmount.add(actual);
            BigDecimal planNet = plan.getReceivableAmount() != null ? plan.getReceivableAmount() : BigDecimal.ZERO;
            planNet = planNet.add(plan.getExchangeDiffAmount() != null ? plan.getExchangeDiffAmount() : BigDecimal.ZERO);
            planNet = planNet.subtract(plan.getReturnAmount() != null ? plan.getReturnAmount() : BigDecimal.ZERO);
            if (planNet.compareTo(BigDecimal.ZERO) > 0)
            {
                totalNetReceivable = totalNetReceivable.add(planNet);
            }

            String status = plan.getPaymentStatus();
            if ("1".equals(status))
            {
                paidCount++;
            }
            else if ("3".equals(status))
            {
                totalPendingAmount = totalPendingAmount.add(planNet.subtract(actual));
                partialCount++;
            }
            else
            {
                totalPendingAmount = totalPendingAmount.add(planNet.subtract(actual));
                pendingCount++;
            }
            // 逾期统计独立于回款状态，仅看overdueFlag
            if ("1".equals(plan.getOverdueFlag()) && !"1".equals(status))
            {
                totalOverdueAmount = totalOverdueAmount.add(planNet.subtract(actual));
                overdueCount++;
            }
        }

        result.put("totalPlanAmount", totalPlanAmount);
        result.put("totalActualAmount", totalActualAmount);
        result.put("totalPendingAmount", totalPendingAmount);
        result.put("totalOverdueAmount", totalOverdueAmount);
        result.put("totalCount", totalCount);
        result.put("paidCount", paidCount);
        result.put("pendingCount", pendingCount);
        result.put("overdueCount", overdueCount);
        result.put("partialCount", partialCount);
        // 回款率：按退货冲减后的净应收计算，避免退货后出现「未收为0但回款率不足100%」
        if (totalNetReceivable.compareTo(BigDecimal.ZERO) > 0)
        {
            BigDecimal rate = totalActualAmount.multiply(new BigDecimal(100))
                .divide(totalNetReceivable, 2, BigDecimal.ROUND_HALF_UP);
            result.put("paymentRate", rate);
        }
        else
        {
            result.put("paymentRate", BigDecimal.ZERO);
        }
        return result;
    }

    @Override
    public List<MkPaymentPlan> selectOrderOptions(Long customerId)
    {
        return mkPaymentPlanMapper.selectOrderOptions(customerId);
    }
}
