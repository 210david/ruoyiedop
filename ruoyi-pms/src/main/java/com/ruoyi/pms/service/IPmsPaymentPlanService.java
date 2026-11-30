package com.ruoyi.pms.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.pms.domain.PmsPaymentPlan;

/**
 * 采购应付信息Service接口
 *
 * @author ruoyi
 * @date 2026-11-29
 */
public interface IPmsPaymentPlanService
{
    List<PmsPaymentPlan> selectPaymentPlanList(PmsPaymentPlan paymentPlan);

    /** 根据采购订单ID查询应付信息 */
    PmsPaymentPlan selectPaymentPlanByOrderId(Long orderId);

    PmsPaymentPlan selectPaymentPlanById(Long planId);

    int insertPaymentPlan(PmsPaymentPlan paymentPlan);

    int updatePaymentPlan(PmsPaymentPlan paymentPlan);

    int deletePaymentPlanByIds(Long[] planIds);

    /** 应付统计：应付总额、已付金额、未付金额、逾期金额、逾期笔数 */
    Map<String, Object> selectPaymentStatistics(PmsPaymentPlan paymentPlan);

    /** 查询可生成应付的采购订单 */
    List<PmsPaymentPlan> selectPayableOrderOptions();

    /** 根据已确认付款记录重新计算应付累计已付金额与状态 */
    void updatePlanActualAmount(Long planId);
}
