package com.ruoyi.pms.mapper;

import java.util.List;
import com.ruoyi.pms.domain.PmsPaymentRecord;

/**
 * 采购实际付款登记Mapper接口
 *
 * @author ruoyi
 * @date 2026-11-29
 */
public interface PmsPaymentRecordMapper
{
    /**
     * 查询实际付款记录
     */
    public PmsPaymentRecord selectPaymentRecordByRecordId(Long recordId);

    /**
     * 查询实际付款记录列表
     */
    public List<PmsPaymentRecord> selectPaymentRecordList(PmsPaymentRecord pmsPaymentRecord);

    /**
     * 根据应付ID查询付款记录列表
     */
    public List<PmsPaymentRecord> selectPaymentRecordByPlanId(Long planId);

    /**
     * 新增实际付款记录
     */
    public int insertPaymentRecord(PmsPaymentRecord pmsPaymentRecord);

    /**
     * 修改实际付款记录
     */
    public int updatePaymentRecord(PmsPaymentRecord pmsPaymentRecord);

    /**
     * 删除实际付款记录
     */
    public int deletePaymentRecordByRecordId(Long recordId);

    /**
     * 批量删除实际付款记录
     */
    public int deletePaymentRecordByRecordIds(Long[] recordIds);
}
