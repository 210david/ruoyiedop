package com.ruoyi.mk.service.impl;

import java.math.BigDecimal;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.MkExchange;
import com.ruoyi.mk.domain.MkExchangeItem;
import com.ruoyi.mk.mapper.MkExchangeMapper;
import com.ruoyi.mk.service.IMkExchangeService;
import com.ruoyi.mk.service.IMkNumberRuleService;

/**
 * 销售换货Service业务层处理
 *
 * @author ruoyi
 */
@Service
public class MkExchangeServiceImpl implements IMkExchangeService
{
    @Autowired
    private MkExchangeMapper mkExchangeMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public List<MkExchange> selectExchangeList(MkExchange exchange)
    {
        return mkExchangeMapper.selectExchangeList(exchange);
    }

    @Override
    public MkExchange selectExchangeById(Long exchangeId)
    {
        MkExchange exchange = mkExchangeMapper.selectExchangeById(exchangeId);
        if (exchange != null)
        {
            exchange.setDetailList(mkExchangeMapper.selectExchangeItems(exchangeId));
        }
        return exchange;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertExchange(MkExchange exchange)
    {
        if (StringUtils.isEmpty(exchange.getExchangeNo()))
        {
            exchange.setExchangeNo(mkNumberRuleService.generateNumber("mk_exchange"));
        }
        // 汇总换货数量
        BigDecimal totalQty = BigDecimal.ZERO;
        if (exchange.getDetailList() != null)
        {
            for (MkExchangeItem item : exchange.getDetailList())
            {
                if (item.getExchangeQty() != null)
                {
                    totalQty = totalQty.add(item.getExchangeQty());
                }
            }
        }
        exchange.setTotalQty(totalQty);
        exchange.setCreateBy(SecurityUtils.getUsername());
        int rows = mkExchangeMapper.insertExchange(exchange);
        insertItems(exchange);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateExchange(MkExchange exchange)
    {
        exchange.setUpdateBy(SecurityUtils.getUsername());
        return mkExchangeMapper.updateExchange(exchange);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteExchangeByIds(Long[] exchangeIds)
    {
        return mkExchangeMapper.deleteExchangeByIds(exchangeIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int approveExchange(Long exchangeId, String status, String opinion)
    {
        MkExchange existing = mkExchangeMapper.selectExchangeById(exchangeId);
        if (existing == null)
        {
            throw new ServiceException("换货单不存在");
        }
        if (!"0".equals(existing.getExchangeStatus()))
        {
            throw new ServiceException("当前状态不允许审批，需为「待审批」");
        }
        MkExchange update = new MkExchange();
        update.setExchangeId(exchangeId);
        update.setExchangeStatus(status);
        update.setApproveOpinion(opinion);
        update.setApproveBy(SecurityUtils.getUsername());
        update.setApproveTime(DateUtils.getNowDate());
        return mkExchangeMapper.updateExchange(update);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int finishExchange(Long exchangeId)
    {
        MkExchange existing = mkExchangeMapper.selectExchangeById(exchangeId);
        if (existing == null)
        {
            throw new ServiceException("换货单不存在");
        }
        if (!"1".equals(existing.getExchangeStatus()))
        {
            throw new ServiceException("当前状态不允许完成，需为「已批准」");
        }
        MkExchange update = new MkExchange();
        update.setExchangeId(exchangeId);
        update.setExchangeStatus("3");
        update.setFinishDate(DateUtils.getNowDate());
        return mkExchangeMapper.updateExchange(update);
    }

    /** 插入换货明细 */
    private void insertItems(MkExchange exchange)
    {
        if (exchange.getDetailList() != null)
        {
            for (MkExchangeItem item : exchange.getDetailList())
            {
                item.setExchangeId(exchange.getExchangeId());
                mkExchangeMapper.insertExchangeItem(item);
            }
        }
    }
}
