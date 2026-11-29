package com.ruoyi.mk.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.mk.domain.billing.ExchangeRefundRequest;
import com.ruoyi.mk.domain.billing.PurchaseBillingRequest;
import com.ruoyi.mk.domain.billing.SaleExchangeRequest;
/**
 * 退货/换货/进货（一步式）Service 接口
 *
 * @author ruoyi
 */
public interface IMkTradeBillingService
{
    /** 已通过退货单一键入库（兼容旧调用：按退货量全量入库） */
    default Map<String, Object> stockInReturn(Long returnId, Long warehouseId)
    {
        return stockInReturn(returnId, warehouseId, null);
    }

    /**
     * 已通过退货单退货入库：按本次数量入所选仓库，
     * 根据累计入库量置状态 5=部分退货入库 / 6=已退货入库
     * @param items [{itemId, quantity}]，为空表示按剩余数量全量入库
     */
    public Map<String, Object> stockInReturn(Long returnId, Long warehouseId, List<Map<String, Object>> items);

    /** 销售换货：换出出库 + 换入入库 同步完成 */
    public Map<String, Object> createSaleExchange(SaleExchangeRequest request);

    /** 进货开单：保存即入库，实际进价回写最新进价 */
    public Map<String, Object> createPurchaseBilling(PurchaseBillingRequest request);

    /** 销售换货（订单驱动）：保存草稿（不过账，status=4） */
    public Map<String, Object> saveExchangeDraft(SaleExchangeRequest request);

    /** 销售换货（订单驱动）：提交审批（草稿/已驳回 → 待审批，不过账，写审批日志） */
    public Map<String, Object> submitExchangeDraft(Long exchangeId, SaleExchangeRequest request);

    /** 销售换货审批：通过(→已通过，待列表一键出入库)或驳回(→可改后重新提交)，写审批日志 */
    public int approveExchange(Long exchangeId, boolean approved, String opinion);

    /** 已通过换货单一键出入库（列表操作）：换出扣库 + 换入入库，重复点击自动拦截 */
    public Map<String, Object> postExchange(Long exchangeId);

    /** 换货单列表 */
    public List<Map<String, Object>> selectExchangeList(String exchangeNo, String customerName, String orderNo, String status,
                                                        String approveBy, String beginTime, String endTime);

    /** 换货单详情（头 + 双向明细 + 审批日志） */
    public Map<String, Object> selectExchangeDetail(Long exchangeId);

    /** 换货差额退款：已完成且差额为应付的换货单，登记退款并回写结算计划 */
    public int refundExchange(ExchangeRefundRequest request);

    /** 作废换货单（已退款禁止；已完成需反向过账回滚库存与差额） */
    public int voidExchange(Long exchangeId, String voidReason);

    /** 删除换货草稿（草稿/已驳回态可删） */
    public int deleteExchangeDraft(Long exchangeId);
}
