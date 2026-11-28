package com.ruoyi.fin.service;

import com.ruoyi.fin.domain.FinExpense;

import java.util.List;

/**
 * 费用管理 Service 接口
 *
 * @author ruoyi
 */
public interface IFinExpenseService
{
    /**
     * 查询费用单列表
     */
    public List<FinExpense> selectExpenseList(FinExpense expense);

    /**
     * 查询费用单
     */
    public FinExpense selectExpenseById(Long expenseId);

    /**
     * 新增费用单
     */
    public int insertExpense(FinExpense expense);

    /**
     * 修改费用单（仅草稿可改）
     */
    public int updateExpense(FinExpense expense);

    /**
     * 审核费用单（auditStatus: 1通过 0驳回）
     */
    public int auditExpense(Long expenseId, String auditStatus, String auditRemark);

    /**
     * 作废费用单
     */
    public int voidExpense(Long expenseId);

    /**
     * 批量删除费用单
     */
    public int deleteExpenseByIds(Long[] expenseIds);

    /**
     * 费用金额合计（按筛选条件）
     */
    public java.math.BigDecimal sumExpenseAmount(FinExpense expense);

    /**
     * 按状态统计单数与金额（status, cnt, amt）
     */
    public java.util.List<java.util.Map<String, Object>> statByStatus(FinExpense expense);
}
