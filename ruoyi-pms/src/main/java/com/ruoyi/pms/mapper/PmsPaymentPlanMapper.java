package com.ruoyi.pms.mapper;

import java.util.List;
import java.util.Map;
import com.ruoyi.pms.domain.PmsPaymentPlan;

/**
 * 采购应付信息Mapper接口
 *
 * @author ruoyi
 * @date 2026-11-29
 */
public interface PmsPaymentPlanMapper
{
    /**
     * 查询采购应付信息
     */
    public PmsPaymentPlan selectPaymentPlanByPlanId(Long planId);

    /**
     * 查询采购应付信息列表
     */
    public List<PmsPaymentPlan> selectPaymentPlanList(PmsPaymentPlan pmsPaymentPlan);

    /**
     * 根据采购订单ID查询应付信息
     */
    public PmsPaymentPlan selectPaymentPlanByOrderId(Long orderId);

    /**
     * 新增采购应付信息
     */
    public int insertPaymentPlan(PmsPaymentPlan pmsPaymentPlan);

    /**
     * 修改采购应付信息
     */
    public int updatePaymentPlan(PmsPaymentPlan pmsPaymentPlan);

    /**
     * 删除采购应付信息
     */
    public int deletePaymentPlanByPlanId(Long planId);

    /**
     * 批量删除采购应付信息
     */
    public int deletePaymentPlanByPlanIds(Long[] planIds);

    /**
     * 统计应付信息（总额、已付、未付、逾期）
     */
    public Map<String, Object> selectPaymentPlanStatistics(PmsPaymentPlan pmsPaymentPlan);

    /**
     * 查询可生成应付的采购订单选项（已审批通过且未生成应付）
     */
    public List<PmsPaymentPlan> selectPayableOrderOptions(PmsPaymentPlan pmsPaymentPlan);

    /**
     * 同步采购订单付款计划的退货冲减金额（有效退货单 = 已审批2/已退货3）
     */
    public int syncReturnAmountByOrderId(Long orderId);

    /**
     * 退货金额变化后按净应付（应付-退货冲减）重算付款状态
     */
    public int refreshPaymentStatusByOrderId(Long orderId);
}
