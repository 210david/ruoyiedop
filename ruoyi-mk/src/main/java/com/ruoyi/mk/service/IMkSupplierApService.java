package com.ruoyi.mk.service;

import java.util.List;
import java.util.Map;

/**
 * 供应商应付台账 Service 接口（纯统计：余额/明细/付款流水）
 *
 * @author ruoyi
 */
public interface IMkSupplierApService
{
    public List<Map<String, Object>> balanceList(String supplierName, String sortField, String sortOrder);

    public List<Map<String, Object>> detailBySupplier(Long supplierId);

    public List<Map<String, Object>> paymentList(Long supplierId);
}
