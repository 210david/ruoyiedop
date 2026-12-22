package com.ruoyi.pjm.service.impl;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.pjm.domain.PjmInvoice;
import com.ruoyi.pjm.mapper.PjmInvoiceMapper;
import com.ruoyi.pjm.service.IPjmInvoiceService;

/**
 * 项目开票记录Service业务层处理
 */
@Service
public class PjmInvoiceServiceImpl implements IPjmInvoiceService
{
    @Autowired
    private PjmInvoiceMapper pjmInvoiceMapper;

    @Autowired
    private IMkNumberRuleService numberRuleService;

    @Override
    public List<PjmInvoice> selectInvoiceList(PjmInvoice pjmInvoice)
    {
        return pjmInvoiceMapper.selectInvoiceList(pjmInvoice);
    }

    @Override
    public PjmInvoice selectInvoiceById(Long invoiceId)
    {
        return pjmInvoiceMapper.selectInvoiceById(invoiceId);
    }

    @Override
    public int insertInvoice(PjmInvoice pjmInvoice)
    {
        if (pjmInvoice.getInvoiceNo() == null || pjmInvoice.getInvoiceNo().isEmpty())
        {
            pjmInvoice.setInvoiceNo(numberRuleService.generateNumber("PJM_INVOICE"));
        }
        pjmInvoice.setCreateBy(SecurityUtils.getUsername());
        pjmInvoice.setCreateTime(DateUtils.getNowDate());
        return pjmInvoiceMapper.insertInvoice(pjmInvoice);
    }

    @Override
    public int updateInvoice(PjmInvoice pjmInvoice)
    {
        PjmInvoice exist = pjmInvoiceMapper.selectInvoiceById(pjmInvoice.getInvoiceId());
        if (exist == null)
        {
            throw new ServiceException("开票记录不存在");
        }
        // 待开票(0)与已开票(1)可修改；已作废(2)为历史记录，不再允许修改
        if ("2".equals(exist.getInvoiceStatus()))
        {
            throw new ServiceException("已作废的发票不能修改");
        }
        pjmInvoice.setUpdateBy(SecurityUtils.getUsername());
        pjmInvoice.setUpdateTime(DateUtils.getNowDate());
        return pjmInvoiceMapper.updateInvoice(pjmInvoice);
    }

    @Override
    public Map<String, Object> selectInvoiceStatusStat(PjmInvoice pjmInvoice)
    {
        PjmInvoice query = new PjmInvoice();
        query.setProjectId(pjmInvoice.getProjectId());
        query.setPaymentId(pjmInvoice.getPaymentId());
        query.setInvoiceNo(pjmInvoice.getInvoiceNo());
        query.setInvoiceType(pjmInvoice.getInvoiceType());
        query.setInvoiceTitle(pjmInvoice.getInvoiceTitle());
        query.setParams(pjmInvoice.getParams());

        List<Map<String, Object>> rows = pjmInvoiceMapper.selectInvoiceStatusStat(query);
        Map<String, Object> result = new LinkedHashMap<>();
        long allCount = 0L;
        BigDecimal allAmount = BigDecimal.ZERO;
        Map<String, Map<String, Object>> byStatus = new LinkedHashMap<>();
        for (Map<String, Object> row : rows)
        {
            String status = String.valueOf(row.get("status"));
            long count = row.get("cnt") == null ? 0L : ((Number) row.get("cnt")).longValue();
            BigDecimal amount = row.get("amount") == null ? BigDecimal.ZERO : new BigDecimal(row.get("amount").toString());
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("count", count);
            item.put("amount", amount);
            byStatus.put(status, item);
            allCount += count;
            allAmount = allAmount.add(amount);
        }
        Map<String, Object> all = new LinkedHashMap<>();
        all.put("count", allCount);
        all.put("amount", allAmount);
        result.put("all", all);
        for (String status : new String[] { "0", "1", "2" })
        {
            Map<String, Object> item = byStatus.get(status);
            if (item == null)
            {
                item = new LinkedHashMap<>();
                item.put("count", 0L);
                item.put("amount", BigDecimal.ZERO);
            }
            result.put(status, item);
        }
        return result;
    }

    @Override
    public int deleteInvoiceByIds(Long[] invoiceIds)
    {
        for (Long invoiceId : invoiceIds)
        {
            PjmInvoice exist = pjmInvoiceMapper.selectInvoiceById(invoiceId);
            if (exist == null)
            {
                continue;
            }
            // 待开票(0)与已作废(2)均可删除；已开票(1)必须先作废
            if ("1".equals(exist.getInvoiceStatus()))
            {
                throw new ServiceException("已开票状态的发票不能直接删除，请先作废后再删除");
            }
        }
        return pjmInvoiceMapper.deleteInvoiceByIds(invoiceIds);
    }

    @Override
    public int issueInvoice(Long invoiceId)
    {
        PjmInvoice exist = pjmInvoiceMapper.selectInvoiceById(invoiceId);
        if (exist == null)
        {
            throw new ServiceException("开票记录不存在");
        }
        if (!"0".equals(exist.getInvoiceStatus()))
        {
            throw new ServiceException("只有待开票状态的发票才能执行开票确认");
        }
        PjmInvoice update = new PjmInvoice();
        update.setInvoiceId(invoiceId);
        update.setUpdateBy(SecurityUtils.getUsername());
        update.setUpdateTime(DateUtils.getNowDate());
        return pjmInvoiceMapper.issueInvoice(update);
    }

    @Override
    public int voidInvoice(Long invoiceId)
    {
        PjmInvoice exist = pjmInvoiceMapper.selectInvoiceById(invoiceId);
        if (exist == null)
        {
            throw new ServiceException("开票记录不存在");
        }
        if (!"1".equals(exist.getInvoiceStatus()))
        {
            throw new ServiceException("只有已开票状态的发票才能作废");
        }
        PjmInvoice update = new PjmInvoice();
        update.setInvoiceId(invoiceId);
        update.setUpdateBy(SecurityUtils.getUsername());
        update.setUpdateTime(DateUtils.getNowDate());
        return pjmInvoiceMapper.voidInvoice(update);
    }
}
