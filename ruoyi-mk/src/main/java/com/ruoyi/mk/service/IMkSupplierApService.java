package com.ruoyi.mk.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.mk.domain.billing.SupplierPaymentRequest;

/**
 * 供应商应付台账 Service 接口
 *
 * @author ruoyi
 */
public interface IMkSupplierApService
{
    public List<Map<String, Object>> balanceList(String supplierName);

    public List<Map<String, Object>> detailBySupplier(Long supplierId);

    public List<Map<String, Object>> paymentList(Long supplierId);

    public List<Map<String, Object>> unpaidPurchases(Long supplierId);

    /** 付款登记：一笔款核销多张进货单（含并发校验） */
    public Map<String, Object> registerPayment(SupplierPaymentRequest request);
}
