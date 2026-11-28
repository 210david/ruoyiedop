package com.ruoyi.mk.mapper;

import java.util.List;
import com.ruoyi.mk.domain.MkQuotation;
import com.ruoyi.mk.domain.MkQuotationDetail;

/**
 * 报价单Mapper接口
 *
 * @author ruoyi
 */
public interface MkQuotationMapper
{
    /**
     * 查询报价单列表
     */
    public List<MkQuotation> selectQuotationList(MkQuotation quotation);

    /**
     * 查询报价单
     */
    public MkQuotation selectQuotationById(Long quotationId);

    /**
     * 查询报价明细
     */
    public List<MkQuotationDetail> selectQuotationItems(Long quotationId);

    /**
     * 新增报价单
     */
    public int insertQuotation(MkQuotation quotation);

    /**
     * 新增报价明细
     */
    public int insertQuotationItem(MkQuotationDetail item);

    /**
     * 修改报价单
     */
    public int updateQuotation(MkQuotation quotation);

    /**
     * 批量删除报价单（软删）
     */
    public int deleteQuotationByIds(Long[] quotationIds);

    /**
     * 删除报价明细
     */
    public int deleteQuotationItemsByQuotationId(Long quotationId);
}
