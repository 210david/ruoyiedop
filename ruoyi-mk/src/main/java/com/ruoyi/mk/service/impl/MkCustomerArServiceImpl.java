package com.ruoyi.mk.service.impl;

import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.mk.mapper.MkCustomerArMapper;
import com.ruoyi.mk.service.IMkCustomerArService;

/**
 * 客户应收台账 Service 实现（纯统计：余额/明细/收款流水）
 *
 * @author ruoyi
 */
@Service
public class MkCustomerArServiceImpl implements IMkCustomerArService
{
    @Autowired
    private MkCustomerArMapper arMapper;

    @Override
    public List<Map<String, Object>> balanceList(String customerName, String sortField, String sortOrder)
    {
        return arMapper.selectArBalanceList(customerName, sortField, sortOrder);
    }

    @Override
    public List<Map<String, Object>> detailByCustomer(Long customerId)
    {
        return arMapper.selectArDetailByCustomer(customerId);
    }

    @Override
    public List<Map<String, Object>> receiptList(Long customerId)
    {
        return arMapper.selectReceiptList(customerId);
    }
}
