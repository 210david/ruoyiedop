package com.ruoyi.pms.service;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import com.ruoyi.pms.domain.PmsPurchaseOrder;

/**
 * 采购订单 Service接口
 *
 * @author ruoyi
 */
public interface IPmsPurchaseOrderService
{
    public List<PmsPurchaseOrder> selectPurchaseOrderList(PmsPurchaseOrder order);
    public PmsPurchaseOrder selectPurchaseOrderById(Long orderId);
    public int insertPurchaseOrder(PmsPurchaseOrder order);
    public int updatePurchaseOrder(PmsPurchaseOrder order);
    public int deletePurchaseOrderByIds(Long[] orderIds);
    public int submitPurchaseOrder(Long orderId);
    public int auditPurchaseOrder(Long orderId, String status, String auditOpinion);
    
    /**
     * 更新采购订单已收数量
     * 
     * @param orderId 采购订单ID
     * @param orderDetailId 采购订单明细ID
     * @param receivedQty 本次收货数量
     * @param receivedAmount 本次收货金额
     * @return 结果
     */
    public int updateOrderReceivedQty(Long orderId, Long orderDetailId, BigDecimal receivedQty, BigDecimal receivedAmount);

    /**
     * 采购订单冲红（红字反冲）：镜像负数入库单 + 库存回退 + 应付冲减，订单回到已下单
     *
     * @param orderId 采购订单ID
     * @param redReason 冲红原因（必填）
     * @return 冲红结果
     */
    public Map<String, Object> redReverseOrder(Long orderId, String redReason);

    /**
     * 采购订单一键入库（参考销售开单出库）：按明细直接入库指定仓库，更新已收数量与订单状态，生成已完成入库单
     *
     * @param orderId 采购订单ID
     * @param warehouseId 入库仓库ID
     * @param reqItems 明细列表 [{itemId: 明细ID, quantity: 本次入库数量}]，为空表示按剩余数量全量入库
     * @return 入库结果
     */
    public Map<String, Object> stockInOrder(Long orderId, Long warehouseId, List<Map<String, Object>> reqItems);
}
