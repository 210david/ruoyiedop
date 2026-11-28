package com.ruoyi.pms.mapper;

import java.util.List;
import com.ruoyi.pms.domain.PmsExchange;
import com.ruoyi.pms.domain.PmsExchangeItem;

/**
 * 采购换货Mapper接口
 *
 * @author ruoyi
 */
public interface PmsExchangeMapper
{
    public List<PmsExchange> selectExchangeList(PmsExchange exchange);

    public PmsExchange selectExchangeById(Long exchangeId);

    public int insertExchange(PmsExchange exchange);

    public int updateExchange(PmsExchange exchange);

    public int deleteExchangeByIds(Long[] exchangeIds);

    public List<PmsExchangeItem> selectExchangeItems(Long exchangeId);

    public int insertExchangeItem(PmsExchangeItem item);
}
