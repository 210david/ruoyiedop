package com.ruoyi.wms.service;

import java.util.List;
import com.ruoyi.wms.domain.WmsLogisticsWaybill;

/**
 * 物流运单Service接口
 *
 * @author ruoyi
 */
public interface IWmsLogisticsWaybillService
{
    public List<WmsLogisticsWaybill> selectWaybillList(WmsLogisticsWaybill waybill);

    public WmsLogisticsWaybill selectWaybillById(Long waybillId);

    public int insertWaybill(WmsLogisticsWaybill waybill);

    public int updateWaybill(WmsLogisticsWaybill waybill);

    public int deleteWaybillByIds(Long[] waybillIds);

    public int shipWaybill(Long waybillId);

    public int signWaybill(Long waybillId);

    public int voidWaybill(Long waybillId);
}
