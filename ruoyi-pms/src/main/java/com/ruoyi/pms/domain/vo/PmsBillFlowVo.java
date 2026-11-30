package com.ruoyi.pms.domain.vo;

import java.math.BigDecimal;
import com.ruoyi.common.annotation.Excel;

/**
 * 采购经营流水导出对象
 *
 * @author ruoyi
 */
public class PmsBillFlowVo
{
    /** 日期 */
    @Excel(name = "日期", width = 20)
    private String billDate;

    /** 单据类型 */
    @Excel(name = "单据类型", width = 14)
    private String billType;

    /** 单据编号 */
    @Excel(name = "单据编号", width = 24)
    private String billNo;

    /** 供应商名称 */
    @Excel(name = "供应商名称", width = 30)
    private String partnerName;

    /** 商品 */
    @Excel(name = "商品", width = 50)
    private String goods;

    /** 金额 */
    @Excel(name = "金额", cellType = Excel.ColumnType.NUMERIC)
    private BigDecimal amount;

    /** 制单人 */
    @Excel(name = "制单人", width = 12)
    private String operName;

    public String getBillDate() { return billDate; }
    public void setBillDate(String billDate) { this.billDate = billDate; }
    public String getBillType() { return billType; }
    public void setBillType(String billType) { this.billType = billType; }
    public String getBillNo() { return billNo; }
    public void setBillNo(String billNo) { this.billNo = billNo; }
    public String getPartnerName() { return partnerName; }
    public void setPartnerName(String partnerName) { this.partnerName = partnerName; }
    public String getGoods() { return goods; }
    public void setGoods(String goods) { this.goods = goods; }
    public BigDecimal getAmount() { return amount; }
    public void setAmount(BigDecimal amount) { this.amount = amount; }
    public String getOperName() { return operName; }
    public void setOperName(String operName) { this.operName = operName; }
}
