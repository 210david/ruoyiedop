package com.ruoyi.pjm.service.impl;

import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.pjm.domain.PjmPayment;
import com.ruoyi.pjm.mapper.PjmPaymentMapper;
import com.ruoyi.pjm.service.IPjmPaymentService;
import com.ruoyi.system.utils.MessageHelper;

/**
 * 项目收款记录Service业务层处理
 */
@Service
public class PjmPaymentServiceImpl implements IPjmPaymentService
{
    private static final Logger log = LoggerFactory.getLogger(PjmPaymentServiceImpl.class);

    @Autowired
    private PjmPaymentMapper pjmPaymentMapper;

    @Autowired
    private IMkNumberRuleService numberRuleService;

    @Autowired
    private MessageHelper messageHelper;

    @Override
    public List<PjmPayment> selectPaymentList(PjmPayment pjmPayment)
    {
        return pjmPaymentMapper.selectPaymentList(pjmPayment);
    }

    @Override
    public PjmPayment selectPaymentById(Long paymentId)
    {
        return pjmPaymentMapper.selectPaymentById(paymentId);
    }

    @Override
    public int insertPayment(PjmPayment pjmPayment)
    {
        if (pjmPayment.getPaymentNo() == null || pjmPayment.getPaymentNo().isEmpty())
        {
            pjmPayment.setPaymentNo(numberRuleService.generateNumber("PJM_PAYMENT"));
        }
        if (pjmPayment.getReceiptType() == null || pjmPayment.getReceiptType().isEmpty())
        {
            pjmPayment.setReceiptType("1");
        }
        pjmPayment.setCreateBy(SecurityUtils.getUsername());
        pjmPayment.setCreateTime(DateUtils.getNowDate());
        int rows = pjmPaymentMapper.insertPayment(pjmPayment);
        closeWarrantyReminderIfSettled(pjmPayment.getProjectId());
        return rows;
    }

    @Override
    public int updatePayment(PjmPayment pjmPayment)
    {
        pjmPayment.setUpdateBy(SecurityUtils.getUsername());
        pjmPayment.setUpdateTime(DateUtils.getNowDate());
        int rows = pjmPaymentMapper.updatePayment(pjmPayment);
        closeWarrantyReminderIfSettled(pjmPayment.getProjectId());
        return rows;
    }

    /** 质保金已收完时，关闭该项目在消息中心的质保金到期提醒（未收完则保留） */
    private void closeWarrantyReminderIfSettled(Long projectId)
    {
        if (projectId == null)
        {
            return;
        }
        try
        {
            Integer outstanding = pjmPaymentMapper.countWarrantyOutstanding(projectId);
            if (outstanding != null && outstanding <= 0)
            {
                messageHelper.markHandled("pjm", projectId);
            }
        }
        catch (Exception e)
        {
            log.warn("关闭质保金到期提醒失败：projectId={}", projectId, e);
        }
    }

    @Override
    public int deletePaymentByIds(Long[] paymentIds)
    {
        return pjmPaymentMapper.deletePaymentByIds(paymentIds);
    }

    @Override
    public List<PjmPayment> selectPaymentSummary(PjmPayment pjmPayment)
    {
        return pjmPaymentMapper.selectPaymentSummary(pjmPayment);
    }
}
