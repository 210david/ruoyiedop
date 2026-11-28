package com.ruoyi.fin.mapper;

import com.ruoyi.fin.domain.FinExpense;

import java.util.List;

/**
 * 费用管理 Mapper 接口
 *
 * @author ruoyi
 */
public interface FinExpenseMapper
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
     * 修改费用单
     */
    public int updateExpense(FinExpense expense);

    /**
     * 删除费用单
     */
    public int deleteExpenseById(Long expenseId);

    /**
     * 批量删除费用单
     */
    public int deleteExpenseByIds(Long[] expenseIds);

    /**
     * 统计费用汇总（金额合计，按筛选条件）
     */
    public java.math.BigDecimal sumExpenseAmount(FinExpense expense);

    /**
     * 按状态统计单数与金额（status, cnt, amt），忽略状态条件本身
     */
    public java.util.List<java.util.Map<String, Object>> statByStatus(FinExpense expense);

    /**
     * 审核费用单（auditStatus: 1通过 0驳回）
     */
    public int auditExpense(@org.apache.ibatis.annotations.Param("expenseId") Long expenseId,
                            @org.apache.ibatis.annotations.Param("auditStatus") String auditStatus,
                            @org.apache.ibatis.annotations.Param("auditBy") String auditBy,
                            @org.apache.ibatis.annotations.Param("auditRemark") String auditRemark);

    /**
     * 作废费用单
     */
    public int voidExpense(@org.apache.ibatis.annotations.Param("expenseId") Long expenseId,
                           @org.apache.ibatis.annotations.Param("updateBy") String updateBy);
}
