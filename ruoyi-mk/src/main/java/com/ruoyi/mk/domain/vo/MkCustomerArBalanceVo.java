package com.ruoyi.mk.domain.vo;

import java.math.BigDecimal;
import com.ruoyi.common.annotation.Excel;

/**
 * 客户应收汇总导出对象（收款流水统计）
 *
 * @author ruoyi
 */
public class MkCustomerArBalanceVo
{
    /** 客户名称 */
    @Excel(name = "客户名称", width = 30)
    private String customerName;

    /** 累计应收 */
    @Excel(name = "累计应收", cellType = Excel.ColumnType.NUMERIC)
    private BigDecimal totalReceivable;

    /** 累计已收 */
    @Excel(name = "累计已收", cellType = Excel.ColumnType.NUMERIC)
    private BigDecimal totalReceived;

    /** 当前剩余应收 */
    @Excel(name = "当前剩余应收", cellType = Excel.ColumnType.NUMERIC)
    private BigDecimal balance;

    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public BigDecimal getTotalReceivable() { return totalReceivable; }
    public void setTotalReceivable(BigDecimal totalReceivable) { this.totalReceivable = totalReceivable; }
    public BigDecimal getTotalReceived() { return totalReceived; }
    public void setTotalReceived(BigDecimal totalReceived) { this.totalReceived = totalReceived; }
    public BigDecimal getBalance() { return balance; }
    public void setBalance(BigDecimal balance) { this.balance = balance; }
}
