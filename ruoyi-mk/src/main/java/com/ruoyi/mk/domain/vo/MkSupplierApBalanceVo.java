package com.ruoyi.mk.domain.vo;

import java.math.BigDecimal;
import com.ruoyi.common.annotation.Excel;

/**
 * 供应商应付汇总导出对象（付款流水统计）
 *
 * @author ruoyi
 */
public class MkSupplierApBalanceVo
{
    /** 供应商名称 */
    @Excel(name = "供应商名称", width = 30)
    private String supplierName;

    /** 累计应付 */
    @Excel(name = "累计应付", cellType = Excel.ColumnType.NUMERIC)
    private BigDecimal totalPayable;

    /** 累计已付 */
    @Excel(name = "累计已付", cellType = Excel.ColumnType.NUMERIC)
    private BigDecimal totalPaid;

    /** 当前应付余额 */
    @Excel(name = "当前应付余额", cellType = Excel.ColumnType.NUMERIC)
    private BigDecimal balance;

    public String getSupplierName() { return supplierName; }
    public void setSupplierName(String supplierName) { this.supplierName = supplierName; }
    public BigDecimal getTotalPayable() { return totalPayable; }
    public void setTotalPayable(BigDecimal totalPayable) { this.totalPayable = totalPayable; }
    public BigDecimal getTotalPaid() { return totalPaid; }
    public void setTotalPaid(BigDecimal totalPaid) { this.totalPaid = totalPaid; }
    public BigDecimal getBalance() { return balance; }
    public void setBalance(BigDecimal balance) { this.balance = balance; }
}
