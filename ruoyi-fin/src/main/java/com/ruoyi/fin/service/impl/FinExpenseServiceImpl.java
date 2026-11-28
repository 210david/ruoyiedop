package com.ruoyi.fin.service.impl;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.fin.domain.FinExpense;
import com.ruoyi.fin.mapper.FinExpenseMapper;
import com.ruoyi.fin.service.IFinExpenseService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;

/**
 * 费用管理 Service 实现
 *
 * <p>【校验规则】
 * <ul>
 *   <li>费用类型、金额（&gt;0）、费用日期必填</li>
 *   <li>单据编号自动生成：FY + yyyyMMdd + 4位流水（按当日递增）</li>
 *   <li>仅草稿（status=0）允许修改；审核通过/作废后不可修改</li>
 *   <li>审核：1=通过，0=驳回（驳回归还草稿状态可继续修改）</li>
 *   <li>会计期间按费用日期自动归集（YYYYMM）</li>
 * </ul></p>
 *
 * @author ruoyi
 */
@Service
public class FinExpenseServiceImpl implements IFinExpenseService
{
    /** 允许的费用类型 */
    private static final List<String> EXPENSE_TYPES = List.of(
            "差旅费", "办公费", "业务招待费", "交通费", "通讯费", "培训费", "其他");

    @Autowired
    private FinExpenseMapper expenseMapper;

    @Override
    public List<FinExpense> selectExpenseList(FinExpense expense)
    {
        return expenseMapper.selectExpenseList(expense);
    }

    @Override
    public FinExpense selectExpenseById(Long expenseId)
    {
        return expenseMapper.selectExpenseById(expenseId);
    }

    @Override
    public int insertExpense(FinExpense expense)
    {
        validate(expense);
        expense.setExpenseNo(generateExpenseNo());
        expense.setCreateBy(SecurityUtils.getUsername());
        return expenseMapper.insertExpense(expense);
    }

    @Override
    public int updateExpense(FinExpense expense)
    {
        validate(expense);
        FinExpense exists = expenseMapper.selectExpenseById(expense.getExpenseId());
        if (exists == null)
        {
            throw new ServiceException("费用单不存在或已删除");
        }
        if (!"0".equals(exists.getStatus()))
        {
            throw new ServiceException("仅草稿状态的费用单允许修改");
        }
        expense.setUpdateBy(SecurityUtils.getUsername());
        return expenseMapper.updateExpense(expense);
    }

    @Override
    public int auditExpense(Long expenseId, String auditStatus, String auditRemark)
    {
        if (!"1".equals(auditStatus) && !"0".equals(auditStatus))
        {
            throw new ServiceException("审核动作无效（1=通过，0=驳回）");
        }
        FinExpense exists = expenseMapper.selectExpenseById(expenseId);
        if (exists == null)
        {
            throw new ServiceException("费用单不存在或已删除");
        }
        if (!"0".equals(exists.getStatus()))
        {
            throw new ServiceException("仅草稿状态的费用单允许审核");
        }
        return expenseMapper.auditExpense(expenseId, auditStatus, SecurityUtils.getUsername(), auditRemark);
    }

    @Override
    public int voidExpense(Long expenseId)
    {
        FinExpense exists = expenseMapper.selectExpenseById(expenseId);
        if (exists == null)
        {
            throw new ServiceException("费用单不存在或已删除");
        }
        if ("2".equals(exists.getStatus()))
        {
            throw new ServiceException("费用单已作废，请勿重复操作");
        }
        return expenseMapper.voidExpense(expenseId, SecurityUtils.getUsername());
    }

    @Override
    public int deleteExpenseByIds(Long[] expenseIds)
    {
        for (Long expenseId : expenseIds)
        {
            FinExpense exists = expenseMapper.selectExpenseById(expenseId);
            if (exists != null && "1".equals(exists.getStatus()))
            {
                throw new ServiceException("已审核的费用单「" + exists.getExpenseNo() + "」不允许删除");
            }
        }
        return expenseMapper.deleteExpenseByIds(expenseIds);
    }

    @Override
    public BigDecimal sumExpenseAmount(FinExpense expense)
    {
        return expenseMapper.sumExpenseAmount(expense);
    }

    @Override
    public List<Map<String, Object>> statByStatus(FinExpense expense)
    {
        return expenseMapper.statByStatus(expense);
    }

    /**
     * 字段校验
     */
    private void validate(FinExpense expense)
    {
        if (expense.getExpenseType() == null || expense.getExpenseType().isEmpty())
        {
            throw new ServiceException("请选择费用类型");
        }
        if (!EXPENSE_TYPES.contains(expense.getExpenseType()))
        {
            throw new ServiceException("无效的费用类型：" + expense.getExpenseType());
        }
        if (expense.getAmount() == null || expense.getAmount().signum() <= 0)
        {
            throw new ServiceException("费用金额必须大于 0");
        }
        if (expense.getExpenseDate() == null)
        {
            throw new ServiceException("请选择费用日期");
        }
    }

    /**
     * 单据编号：FY + yyyyMMdd + 4位当日流水（按当日最大编号递增）
     */
    private synchronized String generateExpenseNo()
    {
        String date = LocalDate.now().format(DateTimeFormatter.ofPattern("yyyyMMdd"));
        String prefix = "FY" + date;
        FinExpense query = new FinExpense();
        query.getParams().put("beginDate", date.substring(0, 4) + "-" + date.substring(4, 6) + "-" + date.substring(6, 8) + " 00:00:00");
        query.getParams().put("endDate", date.substring(0, 4) + "-" + date.substring(4, 6) + "-" + date.substring(6, 8) + " 23:59:59");
        List<FinExpense> today = expenseMapper.selectExpenseList(query);
        int seq = 1;
        for (FinExpense e : today)
        {
            String no = e.getExpenseNo();
            if (no != null && no.startsWith(prefix) && no.length() == prefix.length() + 4)
            {
                try
                {
                    seq = Math.max(seq, Integer.parseInt(no.substring(prefix.length())) + 1);
                }
                catch (NumberFormatException ignored) {}
            }
        }
        return prefix + String.format("%04d", seq);
    }
}
