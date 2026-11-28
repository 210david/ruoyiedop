package com.ruoyi.fin.domain;

import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

import java.math.BigDecimal;

/**
 * 财务预算对象 fin_budget
 *
 * <p>【轻量版范围】预算录入（按会计期间 + 会计科目 + 预算金额），
 * 不含部门/项目维度与审批流；执行数由 fin_voucher_entry
 * （已审核/已记账凭证借方）按科目 + 期间实时汇总，不落库。</p>
 *
 * <p>【唯一约束】同一期间 + 科目仅允许一条预算，由 Service 校验，
 * 并以唯一索引兜底。</p>
 *
 * @author ruoyi
 */
public class FinBudget extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 预算ID */
    private Long budgetId;

    /** 预留账套ID */
    private Long companyId;

    /** 会计期间 YYYYMM */
    @Excel(name = "会计期间")
    private String period;

    /** 会计科目编码 */
    @Excel(name = "科目编码")
    private String subjectCode;

    /** 科目名称（冗余，便于展示与导出） */
    @Excel(name = "科目名称")
    private String subjectName;

    /** 预算金额 */
    @Excel(name = "预算金额")
    private BigDecimal budgetAmount;

    /** 已执行金额（执行查询实时汇总，非表字段） */
    @Excel(name = "已执行金额")
    private BigDecimal usedAmount;

    public Long getBudgetId() { return budgetId; }
    public void setBudgetId(Long budgetId) { this.budgetId = budgetId; }

    public Long getCompanyId() { return companyId; }
    public void setCompanyId(Long companyId) { this.companyId = companyId; }

    public String getPeriod() { return period; }
    public void setPeriod(String period) { this.period = period; }

    public String getSubjectCode() { return subjectCode; }
    public void setSubjectCode(String subjectCode) { this.subjectCode = subjectCode; }

    public String getSubjectName() { return subjectName; }
    public void setSubjectName(String subjectName) { this.subjectName = subjectName; }

    public BigDecimal getBudgetAmount() { return budgetAmount; }
    public void setBudgetAmount(BigDecimal budgetAmount) { this.budgetAmount = budgetAmount; }

    public BigDecimal getUsedAmount() { return usedAmount; }
    public void setUsedAmount(BigDecimal usedAmount) { this.usedAmount = usedAmount; }
}
