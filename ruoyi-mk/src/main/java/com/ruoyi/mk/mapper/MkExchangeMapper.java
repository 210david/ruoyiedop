package com.ruoyi.mk.mapper;

import java.util.List;
import com.ruoyi.mk.domain.MkExchange;
import com.ruoyi.mk.domain.MkExchangeItem;

/**
 * 销售换货Mapper接口
 *
 * @author ruoyi
 */
public interface MkExchangeMapper
{
    public List<MkExchange> selectExchangeList(MkExchange exchange);

    public MkExchange selectExchangeById(Long exchangeId);

    public int insertExchange(MkExchange exchange);

    public int updateExchange(MkExchange exchange);

    public int deleteExchangeByIds(Long[] exchangeIds);

    public List<MkExchangeItem> selectExchangeItems(Long exchangeId);

    public int insertExchangeItem(MkExchangeItem item);
}
