package com.ruoyi.mk.service.impl;

import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.mk.mapper.MkSupplierApMapper;
import com.ruoyi.mk.service.IMkSupplierApService;

/**
 * 供应商应付台账 Service 实现（纯统计：余额/明细/付款流水）
 *
 * @author ruoyi
 */
@Service
public class MkSupplierApServiceImpl implements IMkSupplierApService
{
    @Autowired
    private MkSupplierApMapper apMapper;

    @Override
    public List<Map<String, Object>> balanceList(String supplierName, String sortField, String sortOrder)
    {
        return apMapper.selectApBalanceList(supplierName, sortField, sortOrder);
    }

    @Override
    public List<Map<String, Object>> detailBySupplier(Long supplierId)
    {
        return apMapper.selectApDetailBySupplier(supplierId);
    }

    @Override
    public List<Map<String, Object>> paymentList(Long supplierId)
    {
        return apMapper.selectPaymentList(supplierId);
    }
}
