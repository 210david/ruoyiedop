package com.ruoyi.wms.mapper;

import java.util.List;
import com.ruoyi.wms.domain.WmsLogisticsWaybill;

/**
 * 物流运单Mapper接口
 *
 * @author ruoyi
 */
public interface WmsLogisticsWaybillMapper
{
    public List<WmsLogisticsWaybill> selectWaybillList(WmsLogisticsWaybill waybill);

    public WmsLogisticsWaybill selectWaybillById(Long waybillId);

    public int insertWaybill(WmsLogisticsWaybill waybill);

    public int updateWaybill(WmsLogisticsWaybill waybill);

    public int deleteWaybillByIds(Long[] waybillIds);
}
