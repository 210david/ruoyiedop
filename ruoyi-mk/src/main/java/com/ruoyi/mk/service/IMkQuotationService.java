package com.ruoyi.mk.service;

import java.util.List;
import com.ruoyi.mk.domain.MkQuotation;

/**
 * 报价单Service接口
 *
 * @author ruoyi
 */
public interface IMkQuotationService
{
    /**
     * 查询报价单列表
     */
    public List<MkQuotation> selectQuotationList(MkQuotation quotation);

    /**
     * 查询报价单（含明细）
     */
    public MkQuotation selectQuotationById(Long quotationId);

    /**
     * 新增报价单
     */
    public int insertQuotation(MkQuotation quotation);

    /**
     * 修改报价单
     */
    public int updateQuotation(MkQuotation quotation);

    /**
     * 批量删除报价单
     */
    public int deleteQuotationByIds(Long[] quotationIds);

    /**
     * 报价单提交（草稿/已驳回 → 待审核）
     */
    public int submitQuotation(Long quotationId);

    /**
     * 报价单作废（草稿/待审核/已审核 → 已作废）
     */
    public int voidQuotation(Long quotationId, String voidReason);

    /**
     * 报价单审核（待审核 → 已审核/已驳回）
     */
    public int auditQuotation(Long quotationId, String status, String auditOpinion);

    /**
     * 报价单转销售订单（已审核 → 已转订单），返回生成的销售订单编号
     */
    public String convertToOrder(Long quotationId);
}
