package com.ruoyi.mk.mapper;

import java.util.List;
import com.ruoyi.mk.domain.MkSaleExchangeApproveLog;

/**
 * 销售换货审批记录 Mapper
 *
 * @author ruoyi
 */
public interface MkSaleExchangeApproveLogMapper
{
    List<MkSaleExchangeApproveLog> selectApproveLogByExchangeId(Long exchangeId);

    int insertApproveLog(MkSaleExchangeApproveLog approveLog);

    int deleteApproveLogByExchangeId(Long exchangeId);
}
