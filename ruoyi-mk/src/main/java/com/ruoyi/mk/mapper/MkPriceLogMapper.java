package com.ruoyi.mk.mapper;

import java.util.List;
import com.ruoyi.mk.domain.MkPriceLog;

/**
 * 客户商品价格变更日志 Mapper
 *
 * @author ruoyi
 */
public interface MkPriceLogMapper
{
    public List<MkPriceLog> selectLogList(MkPriceLog log);

    public int insertPriceLog(MkPriceLog log);
}
