package com.ruoyi.wms.service;

import java.util.List;
import com.ruoyi.wms.domain.WmsInboundOrder;

public interface IWmsInboundOrderService
{
    public List<WmsInboundOrder> selectInboundOrderList(WmsInboundOrder order);
    public WmsInboundOrder selectInboundOrderById(Long orderId);
    public int insertInboundOrder(WmsInboundOrder order);
    public int insertAndSubmitInboundOrder(WmsInboundOrder order);
    /** 仓库级模式：新增并直接完成入库（保存即入库） */
    public int insertAndReceiveInboundOrder(WmsInboundOrder order);
    public int updateInboundOrder(WmsInboundOrder order);
    public int deleteInboundOrderByIds(Long[] orderIds);
    public String generateOrderNo();
    public int doReceive(Long orderId, Long detailId, java.math.BigDecimal receivedQty,
                         java.util.Date productionDate, java.util.Date expiryDate, String extBatchNo);
    /** 仓库级模式一键入库：按计划数量批量收货并自动入库 */
    public int batchReceive(Long orderId);
    public int doPutaway(Long orderId, Long detailId, Long locationId, java.math.BigDecimal putawayQty);
    public int submitInboundOrder(Long orderId);
}
