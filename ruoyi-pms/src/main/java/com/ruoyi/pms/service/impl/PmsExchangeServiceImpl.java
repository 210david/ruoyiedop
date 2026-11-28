package com.ruoyi.pms.service.impl;

import java.math.BigDecimal;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.pms.domain.PmsExchange;
import com.ruoyi.pms.domain.PmsExchangeItem;
import com.ruoyi.pms.mapper.PmsExchangeMapper;
import com.ruoyi.pms.service.IPmsExchangeService;

/**
 * 采购换货Service业务层处理
 *
 * @author ruoyi
 */
@Service
public class PmsExchangeServiceImpl implements IPmsExchangeService
{
    @Autowired
    private PmsExchangeMapper pmsExchangeMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public List<PmsExchange> selectExchangeList(PmsExchange exchange)
    {
        return pmsExchangeMapper.selectExchangeList(exchange);
    }

    @Override
    public PmsExchange selectExchangeById(Long exchangeId)
    {
        PmsExchange exchange = pmsExchangeMapper.selectExchangeById(exchangeId);
        if (exchange != null)
        {
            exchange.setDetailList(pmsExchangeMapper.selectExchangeItems(exchangeId));
        }
        return exchange;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertExchange(PmsExchange exchange)
    {
        if (StringUtils.isEmpty(exchange.getExchangeNo()))
        {
            exchange.setExchangeNo(mkNumberRuleService.generateNumber("pms_exchange"));
        }
        // 汇总换货数量
        BigDecimal totalQty = BigDecimal.ZERO;
        if (exchange.getDetailList() != null)
        {
            for (PmsExchangeItem item : exchange.getDetailList())
            {
                if (item.getExchangeQty() != null)
                {
                    totalQty = totalQty.add(item.getExchangeQty());
                }
            }
        }
        exchange.setTotalQty(totalQty);
        // 状态默认待审批（前端未传时兜底，避免插入 NULL 导致流转失效）
        if (StringUtils.isEmpty(exchange.getExchangeStatus()))
        {
            exchange.setExchangeStatus("0");
        }
        exchange.setCreateBy(SecurityUtils.getUsername());
        int rows = pmsExchangeMapper.insertExchange(exchange);
        insertItems(exchange);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateExchange(PmsExchange exchange)
    {
        exchange.setUpdateBy(SecurityUtils.getUsername());
        return pmsExchangeMapper.updateExchange(exchange);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteExchangeByIds(Long[] exchangeIds)
    {
        return pmsExchangeMapper.deleteExchangeByIds(exchangeIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int approveExchange(Long exchangeId, String status, String opinion)
    {
        PmsExchange existing = pmsExchangeMapper.selectExchangeById(exchangeId);
        if (existing == null)
        {
            throw new ServiceException("换货单不存在");
        }
        if (!"0".equals(existing.getExchangeStatus()))
        {
            throw new ServiceException("当前状态不允许审批，需为「待审批」");
        }
        PmsExchange update = new PmsExchange();
        update.setExchangeId(exchangeId);
        update.setExchangeStatus(status);
        update.setApproveOpinion(opinion);
        update.setApproveBy(SecurityUtils.getUsername());
        update.setApproveTime(DateUtils.getNowDate());
        return pmsExchangeMapper.updateExchange(update);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int finishExchange(Long exchangeId)
    {
        PmsExchange existing = pmsExchangeMapper.selectExchangeById(exchangeId);
        if (existing == null)
        {
            throw new ServiceException("换货单不存在");
        }
        if (!"1".equals(existing.getExchangeStatus()))
        {
            throw new ServiceException("当前状态不允许完成，需为「已批准」");
        }
        PmsExchange update = new PmsExchange();
        update.setExchangeId(exchangeId);
        update.setExchangeStatus("3");
        update.setFinishDate(DateUtils.getNowDate());
        return pmsExchangeMapper.updateExchange(update);
    }

    /** 插入换货明细 */
    private void insertItems(PmsExchange exchange)
    {
        if (exchange.getDetailList() != null)
        {
            for (PmsExchangeItem item : exchange.getDetailList())
            {
                item.setExchangeId(exchange.getExchangeId());
                pmsExchangeMapper.insertExchangeItem(item);
            }
        }
    }
}
