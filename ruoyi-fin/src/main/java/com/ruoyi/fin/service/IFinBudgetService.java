package com.ruoyi.fin.service;

import com.ruoyi.fin.domain.FinBudget;

import java.util.List;

/**
 * 财务预算 Service 接口
 *
 * @author ruoyi
 */
public interface IFinBudgetService
{
    /**
     * 查询预算列表（含执行数）
     */
    public List<FinBudget> selectBudgetList(FinBudget budget);

    /**
     * 查询预算
     */
    public FinBudget selectBudgetById(Long budgetId);

    /**
     * 新增预算
     */
    public int insertBudget(FinBudget budget);

    /**
     * 修改预算
     */
    public int updateBudget(FinBudget budget);

    /**
     * 删除预算
     */
    public int deleteBudgetByIds(Long[] budgetIds);
}
