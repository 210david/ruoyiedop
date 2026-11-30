package com.ruoyi.mk.mapper;

import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 退货/换货/进货 打印查询 Mapper
 *
 * @author ruoyi
 */
public interface MkTradeQueryMapper
{
    public Map<String, Object> selectSaleReturnForPrint(@Param("returnNo") String returnNo);

    public Map<String, Object> selectSaleExchangeForPrint(@Param("exchangeNo") String exchangeNo);

    public Map<String, Object> selectPurchaseForPrint(@Param("billNo") String billNo);
}
