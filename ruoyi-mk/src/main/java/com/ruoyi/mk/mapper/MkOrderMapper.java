package com.ruoyi.mk.mapper;

import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.mk.domain.MkOrder;
import com.ruoyi.mk.domain.MkOrderItem;

public interface MkOrderMapper
{
    public List<MkOrder> selectOrderList(MkOrder order);
    /** 业务单据可选订单：return=可退货订单，exchange=可换货订单 */
    public List<Map<String, Object>> selectBizOrderOptions(@Param("bizType") String bizType);
    /** 订单商品的可退/可换明细（已发货 - 已退货 - 已换回） */
    public List<Map<String, Object>> selectOrderReturnableItems(Long orderId);
    /** 订单某商品当前净可退/可换数量 */
    public java.math.BigDecimal selectNetReturnableQty(@Param("orderId") Long orderId, @Param("materialId") Long materialId);
    /** 按订单号查询订单ID */
    public Long selectOrderIdByNo(@Param("orderNo") String orderNo);
    public MkOrder selectOrderById(Long orderId);
    public int insertOrder(MkOrder order);
    public int updateOrder(MkOrder order);
    public int deleteOrderByIds(Long[] orderIds);
    /** 订单明细 */
    public List<MkOrderItem> selectOrderItems(Long orderId);
    public int insertOrderItem(MkOrderItem item);
    public int deleteOrderItemsByOrderId(Long orderId);
    /** 订单发货（更新订单物流信息和状态） */
    public int deliverOrder(MkOrder order);

    /** 更新明细已发货数量 */
    public int updateItemShippedQty(MkOrderItem item);
}
