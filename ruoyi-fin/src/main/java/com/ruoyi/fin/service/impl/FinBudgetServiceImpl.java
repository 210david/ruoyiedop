package com.ruoyi.fin.service.impl;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.fin.domain.FinBudget;
import com.ruoyi.fin.mapper.FinBudgetMapper;
import com.ruoyi.fin.mapper.FinSubjectMapper;
import com.ruoyi.fin.domain.FinSubject;
import com.ruoyi.fin.service.IFinBudgetService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * 财务预算 Service 实现
 *
 * <p>【校验规则】
 * <ul>
 *   <li>期间格式必须为 YYYYMM</li>
 *   <li>科目必须存在且启用，科目名称冗余落库</li>
 *   <li>同一期间 + 科目仅允许一条预算（唯一索引兜底）</li>
 *   <li>预算金额必须大于 0（金额等于 0 的预算无管控意义）</li>
 *   <li>允许修改已产生执行数的预算（实际业务中常需调整预算）</li>
 * </ul></p>
 *
 * @author ruoyi
 */
@Service
public class FinBudgetServiceImpl implements IFinBudgetService
{
    @Autowired
    private FinBudgetMapper budgetMapper;

    @Autowired
    private FinSubjectMapper subjectMapper;

    @Override
    public List<FinBudget> selectBudgetList(FinBudget budget)
    {
        return budgetMapper.selectBudgetList(budget);
    }

    @Override
    public FinBudget selectBudgetById(Long budgetId)
    {
        return budgetMapper.selectBudgetById(budgetId);
    }

    @Override
    public int insertBudget(FinBudget budget)
    {
        validate(budget);
        checkUnique(budget, null);
        budget.setCreateBy(SecurityUtils.getUsername());
        return budgetMapper.insertBudget(budget);
    }

    @Override
    public int updateBudget(FinBudget budget)
    {
        validate(budget);
        if (budgetMapper.selectBudgetById(budget.getBudgetId()) == null)
        {
            throw new ServiceException("预算记录不存在或已删除");
        }
        checkUnique(budget, budget.getBudgetId());
        budget.setUpdateBy(SecurityUtils.getUsername());
        return budgetMapper.updateBudget(budget);
    }

    @Override
    public int deleteBudgetByIds(Long[] budgetIds)
    {
        return budgetMapper.deleteBudgetByIds(budgetIds);
    }

    /**
     * 字段校验：期间格式、科目有效性、金额
     */
    private void validate(FinBudget budget)
    {
        if (budget.getPeriod() == null || !budget.getPeriod().matches("^\\d{6}$"))
        {
            throw new ServiceException("会计期间格式必须为 YYYYMM，如 202611");
        }
        if (budget.getBudgetAmount() == null || budget.getBudgetAmount().signum() <= 0)
        {
            throw new ServiceException("预算金额必须大于 0");
        }
        if (budget.getSubjectCode() == null || budget.getSubjectCode().isEmpty())
        {
            throw new ServiceException("请选择预算科目");
        }
        FinSubject subject = subjectMapper.selectSubjectByCode(budget.getSubjectCode());
        if (subject == null || !"0".equals(subject.getStatus()))
        {
            throw new ServiceException("预算科目不存在或已停用：" + budget.getSubjectCode());
        }
        budget.setSubjectName(subject.getSubjectName());
    }

    /**
     * 同一期间 + 科目唯一校验
     *
     * <p>注意：selectBudgetList 的 subjectCode 条件为前缀匹配（服务列表过滤），
     * 此处必须按科目编码精确比较，否则上级科目有预算会错误拦截其下级科目的新增。
     * 最终由数据库 uk_period_subject 唯一索引兜底并发窗口。</p>
     */
    private void checkUnique(FinBudget budget, Long excludeId)
    {
        FinBudget query = new FinBudget();
        query.setPeriod(budget.getPeriod());
        query.setSubjectCode(budget.getSubjectCode());
        for (FinBudget exists : budgetMapper.selectBudgetList(query))
        {
            // 跳过自身（修改场景）
            if (excludeId != null && excludeId.equals(exists.getBudgetId()))
            {
                continue;
            }
            // 列表查询为前缀匹配，仅科目编码精确相同才算重复
            if (budget.getSubjectCode().equals(exists.getSubjectCode()))
            {
                throw new ServiceException("该科目在 " + budget.getPeriod() + " 期间已存在预算，请直接修改原预算");
            }
        }
    }
}
