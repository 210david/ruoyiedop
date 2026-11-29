package com.ruoyi.pms.service;

import java.util.List;
import com.ruoyi.pms.domain.PmsPaymentRecord;

/**
 * 采购实际付款登记Service接口
 *
 * @author ruoyi
 * @date 2026-11-29
 */
public interface IPmsPaymentRecordService
{
    List<PmsPaymentRecord> selectPaymentRecordList(PmsPaymentRecord record);

    List<PmsPaymentRecord> selectPaymentRecordByPlanId(Long planId);

    PmsPaymentRecord selectPaymentRecordById(Long recordId);

    int insertPaymentRecord(PmsPaymentRecord record);

    int updatePaymentRecord(PmsPaymentRecord record);

    int deletePaymentRecordByIds(Long[] recordIds);

    /** 确认付款记录（1=确认 2=驳回） */
    int confirmPaymentRecord(Long recordId, String confirmStatus, String remark);
}
