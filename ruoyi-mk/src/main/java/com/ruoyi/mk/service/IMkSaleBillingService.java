package com.ruoyi.mk.service;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import com.ruoyi.mk.domain.billing.SaleBillingRequest;

/**
 * 销售开单（一步式）Service 接口
 *
 * @author ruoyi
 */
public interface IMkSaleBillingService
{
    /**
     * 开单即出货：生成销售订单（已审核）+ 生成出库单（已完成，直接扣库存）+ 价格回写
     * @return orderId, orderNo, outboundNo 等结果信息
     */
    public Map<String, Object> createBilling(SaleBillingRequest request);

    /**
     * 已审核订单一键出库（兼容旧调用：按剩余数量全量出库）
     * @return outboundNo, totalAmount 等结果信息
     */
    default Map<String, Object> outboundOrder(Long orderId, Long warehouseId)
    {
        return outboundOrder(orderId, warehouseId, null);
    }

    /**
     * 已审核订单开单出库：按本次数量扣减库存、生成出库单、自动建发货单，
     * 并根据剩余量置状态 3=部分出库发货 / 4=已出库发货
     * @param items 明细列表 [{itemId, quantity}]，为空表示按剩余数量全量出库
     * @return outboundNo, shipmentNo, orderStatus, totalAmount 等结果信息
     */
    public Map<String, Object> outboundOrder(Long orderId, Long warehouseId, List<Map<String, Object>> items);

    /**
     * 开单出库弹窗可用库存：按订单明细商品，返回物料 -> 仓库 -> 可用库存（qty - lock_qty）的嵌套映射
     */
    public Map<Long, Map<Long, BigDecimal>> getOutboundStock(Long orderId);

    /**
     * 销售开单冲红（红字反冲）：对已出库订单整单反向对冲——
     * 按原出库单生成镜像负数出库单、库存按批次回补、原单标记已冲红、
     * 关联发货单取消（软删+备注）、订单明细已出库数量清零、状态回到已审核可重新开单
     * @param redReason 冲红原因（必填）
     * @return redOutboundNos 冲红单号列表等结果信息
     */
    public Map<String, Object> redReverseOrder(Long orderId, String redReason);
}
