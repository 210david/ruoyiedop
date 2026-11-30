package com.ruoyi.pms.service.impl;

import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.pms.domain.PmsPaymentPlan;
import com.ruoyi.pms.domain.PmsPaymentRecord;
import com.ruoyi.pms.mapper.PmsPaymentPlanMapper;
import com.ruoyi.pms.mapper.PmsPaymentRecordMapper;
import com.ruoyi.pms.service.IPmsPaymentRecordService;

/**
 * 采购实际付款登记Service业务层处理
 *
 * @author ruoyi
 * @date 2026-11-29
 */
@Service
public class PmsPaymentRecordServiceImpl implements IPmsPaymentRecordService
{
    @Autowired
    private PmsPaymentRecordMapper pmsPaymentRecordMapper;

    @Autowired
    private PmsPaymentPlanMapper pmsPaymentPlanMapper;

    @Autowired
    private com.ruoyi.pms.service.IPmsPaymentPlanService pmsPaymentPlanService;

    @Override
    public List<PmsPaymentRecord> selectPaymentRecordList(PmsPaymentRecord record)
    {
        return pmsPaymentRecordMapper.selectPaymentRecordList(record);
    }

    @Override
    public List<PmsPaymentRecord> selectPaymentRecordByPlanId(Long planId)
    {
        return pmsPaymentRecordMapper.selectPaymentRecordByPlanId(planId);
    }

    @Override
    public PmsPaymentRecord selectPaymentRecordById(Long recordId)
    {
        return pmsPaymentRecordMapper.selectPaymentRecordByRecordId(recordId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertPaymentRecord(PmsPaymentRecord record)
    {
        if (record.getPlanId() == null)
        {
            throw new ServiceException("请选择应付信息");
        }
        PmsPaymentPlan plan = pmsPaymentPlanMapper.selectPaymentPlanByPlanId(record.getPlanId());
        if (plan == null)
        {
            throw new ServiceException("应付信息不存在");
        }
        if (record.getThisAmount() == null || record.getThisAmount().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("本次付款金额必须大于0");
        }
        BigDecimal unpaid = plan.getPlanAmount().subtract(
            plan.getActualAmount() != null ? plan.getActualAmount() : BigDecimal.ZERO);
        if (record.getThisAmount().compareTo(unpaid) > 0)
        {
            throw new ServiceException("本次付款金额不能大于未付金额 " + unpaid);
        }
        if (record.getPaymentDate() == null)
        {
            throw new ServiceException("请选择付款日期");
        }
        record.setOrderId(plan.getOrderId());
        record.setOrderNo(plan.getOrderNo());
        record.setSupplierId(plan.getSupplierId());
        record.setConfirmStatus("0");
        record.setCreateBy(SecurityUtils.getUsername());
        record.setCreateTime(DateUtils.getNowDate());
        return pmsPaymentRecordMapper.insertPaymentRecord(record);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updatePaymentRecord(PmsPaymentRecord record)
    {
        PmsPaymentRecord db = pmsPaymentRecordMapper.selectPaymentRecordByRecordId(record.getRecordId());
        if (db == null)
        {
            throw new ServiceException("付款记录不存在");
        }
        if (!"0".equals(db.getConfirmStatus()))
        {
            throw new ServiceException("只有待确认状态的付款记录才能修改");
        }
        if (record.getThisAmount() != null)
        {
            PmsPaymentPlan plan = pmsPaymentPlanMapper.selectPaymentPlanByPlanId(db.getPlanId());
            if (plan != null)
            {
                BigDecimal unpaid = plan.getPlanAmount().subtract(
                    plan.getActualAmount() != null ? plan.getActualAmount() : BigDecimal.ZERO);
                if (record.getThisAmount().compareTo(unpaid.add(db.getThisAmount())) > 0)
                {
                    throw new ServiceException("本次付款金额不能大于未付金额 " + unpaid.add(db.getThisAmount()));
                }
            }
        }
        record.setUpdateBy(SecurityUtils.getUsername());
        return pmsPaymentRecordMapper.updatePaymentRecord(record);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePaymentRecordByIds(Long[] recordIds)
    {
        java.util.Set<Long> planIds = new java.util.HashSet<>();
        for (Long recordId : recordIds)
        {
            PmsPaymentRecord db = pmsPaymentRecordMapper.selectPaymentRecordByRecordId(recordId);
            if (db == null)
            {
                continue;
            }
            if ("1".equals(db.getConfirmStatus()))
            {
                throw new ServiceException("已确认的付款记录不允许删除");
            }
            planIds.add(db.getPlanId());
        }
        int rows = pmsPaymentRecordMapper.deletePaymentRecordByRecordIds(recordIds);
        for (Long planId : planIds)
        {
            pmsPaymentPlanService.updatePlanActualAmount(planId);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int confirmPaymentRecord(Long recordId, String confirmStatus, String remark)
    {
        PmsPaymentRecord db = pmsPaymentRecordMapper.selectPaymentRecordByRecordId(recordId);
        if (db == null)
        {
            throw new ServiceException("付款记录不存在");
        }
        if (!"0".equals(db.getConfirmStatus()))
        {
            throw new ServiceException("该付款记录已处理，请勿重复操作");
        }
        if (!"1".equals(confirmStatus) && !"2".equals(confirmStatus))
        {
            throw new ServiceException("无效的确认操作");
        }
        PmsPaymentRecord update = new PmsPaymentRecord();
        update.setRecordId(recordId);
        update.setConfirmStatus(confirmStatus);
        update.setConfirmBy(SecurityUtils.getUsername());
        update.setConfirmTime(DateUtils.getNowDate());
        if (remark != null)
        {
            update.setRemark(remark);
        }
        int rows = pmsPaymentRecordMapper.updatePaymentRecord(update);
        // 确认后重新计算应付累计已付金额与状态
        if ("1".equals(confirmStatus))
        {
            pmsPaymentPlanService.updatePlanActualAmount(db.getPlanId());
        }
        return rows;
    }
}
