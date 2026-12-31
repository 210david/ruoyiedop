package com.ruoyi.aps.service;

import java.util.List;
import com.ruoyi.aps.domain.ApsDemand;

/**
 * 待排产需求 Service 接口
 *
 * @author ruoyi
 */
public interface IApsDemandService
{
    public List<ApsDemand> selectDemandList(ApsDemand demand);

    public ApsDemand selectDemandById(Long demandId);

    /** 从营销销售订单同步待排产需求（已审核且未取消的订单明细，跳过已同步行） */
    public String syncFromSaleOrders();

    public int insertDemand(ApsDemand demand);

    public int updateDemand(ApsDemand demand);

    public int deleteDemandByIds(Long[] demandIds);
}
