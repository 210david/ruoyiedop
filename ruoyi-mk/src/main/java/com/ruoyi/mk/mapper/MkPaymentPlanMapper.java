package com.ruoyi.mk.mapper;

import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.mk.domain.MkPaymentPlan;

public interface MkPaymentPlanMapper
{
    public List<MkPaymentPlan> selectPaymentPlanList(MkPaymentPlan paymentPlan);
    public MkPaymentPlan selectPaymentPlanById(Long planId);
    public int insertPaymentPlan(MkPaymentPlan paymentPlan);
    public int updatePaymentPlan(MkPaymentPlan paymentPlan);
    public int deletePaymentPlanByIds(Long[] planIds);
    /** 根据合同ID查询回款计划 */
    public List<MkPaymentPlan> selectPaymentPlanByContractId(Long contractId);
    /** 根据合同ID删除回款计划 */
    public int deletePaymentPlanByContractId(Long contractId);
    /** 查询已逾期但未回款的计划 */
    public List<MkPaymentPlan> selectOverduePaymentPlans();
    /** 查询客户可收款的销售订单（含订单金额、已审核退货金额） */
    public List<MkPaymentPlan> selectOrderOptions(@Param("customerId") Long customerId);
    /** 查询单个订单的收款要素 */
    public MkPaymentPlan selectOrderOptionById(@Param("orderId") Long orderId);
    /** 统计订单已创建的收款计划数量 */
    public int countPaymentPlanByOrderId(@Param("orderId") Long orderId);
    /** 按订单退货单同步收款计划退货金额 */
    public int syncReturnAmountByOrderId(@Param("orderId") Long orderId);
    /** 按订单换货单同步收款计划换货差额（正=应收，负=应退） */
    public int syncExchangeDiffByOrderId(@Param("orderId") Long orderId);
    /** 订单退货退款记录（已退金额>0） */
    public java.util.List<java.util.Map<String, Object>> selectReturnRefundRecords(@Param("orderId") Long orderId);
    /** 订单换货退款记录（已退金额>0） */
    public java.util.List<java.util.Map<String, Object>> selectExchangeRefundRecords(@Param("orderId") Long orderId);
    /** 退货金额变化后按净应收重算回款状态 */
    public int refreshPaymentStatusByOrderId(@Param("orderId") Long orderId);
    /** 查询订单关联的收款计划ID */
    public List<Long> selectPlanIdsByOrderIds(@Param("orderIds") Long[] orderIds);
    /** 查询订单收款计划实收金额 */
    public java.math.BigDecimal selectActualAmountByOrderId(@Param("orderId") Long orderId);
    /** 订单金额变化时同步计划金额与应收金额（未收款、未退货时） */
    public int updateAmountByOrderId(@Param("orderId") Long orderId, @Param("orderAmount") java.math.BigDecimal orderAmount);
    /** 按来源业务单号统计已生成的结算计划（防止重复生成） */
    public int countBySource(@Param("sourceType") String sourceType, @Param("sourceNo") String sourceNo);
    /** 按来源与结算方向查询结算计划 */
    public MkPaymentPlan selectBySource(@Param("sourceType") String sourceType, @Param("sourceNo") String sourceNo, @Param("settleDirection") String settleDirection);
}
