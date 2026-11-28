package com.ruoyi.mk.service;

import java.util.List;
import com.ruoyi.mk.domain.MkExchange;

/**
 * 销售换货Service接口
 *
 * @author ruoyi
 */
public interface IMkExchangeService
{
    public List<MkExchange> selectExchangeList(MkExchange exchange);

    public MkExchange selectExchangeById(Long exchangeId);

    public int insertExchange(MkExchange exchange);

    public int updateExchange(MkExchange exchange);

    public int deleteExchangeByIds(Long[] exchangeIds);

    public int approveExchange(Long exchangeId, String status, String opinion);

    public int finishExchange(Long exchangeId);
}
