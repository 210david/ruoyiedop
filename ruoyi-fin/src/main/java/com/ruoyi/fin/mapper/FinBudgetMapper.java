package com.ruoyi.fin.mapper;

import com.ruoyi.fin.domain.FinBudget;

import java.math.BigDecimal;
import java.util.List;

/**
 * 财务预算 Mapper 接口
 *
 * @author ruoyi
 */
public interface FinBudgetMapper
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
    public int deleteBudgetById(Long budgetId);

    /**
     * 批量删除预算
     */
    public int deleteBudgetByIds(Long[] budgetIds);

    /**
     * 查询指定科目 + 期间的实际发生额（已审核/已记账凭证借方合计）
     *
     * @param period      会计期间 YYYYMM
     * @param subjectCode 科目编码（前缀匹配，含下级科目）
     */
    public BigDecimal selectUsedAmount(String period, String subjectCode);
}
