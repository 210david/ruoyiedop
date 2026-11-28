package com.ruoyi.pms.service;

import java.util.List;
import com.ruoyi.pms.domain.PmsExchange;

/**
 * 采购换货Service接口
 *
 * @author ruoyi
 */
public interface IPmsExchangeService
{
    public List<PmsExchange> selectExchangeList(PmsExchange exchange);

    public PmsExchange selectExchangeById(Long exchangeId);

    public int insertExchange(PmsExchange exchange);

    public int updateExchange(PmsExchange exchange);

    public int deleteExchangeByIds(Long[] exchangeIds);

    /** 审批（status: 1批准 / 2驳回） */
    public int approveExchange(Long exchangeId, String status, String opinion);

    /** 完成换货 */
    public int finishExchange(Long exchangeId);
}
