package com.ruoyi.mk.service;

import java.util.List;
import java.util.Map;

/**
 * 客户应收台账 Service 接口（纯统计：余额/明细/收款流水）
 *
 * @author ruoyi
 */
public interface IMkCustomerArService
{
    public List<Map<String, Object>> balanceList(String customerName, String sortField, String sortOrder);

    public List<Map<String, Object>> detailByCustomer(Long customerId);

    public List<Map<String, Object>> receiptList(Long customerId);
}
