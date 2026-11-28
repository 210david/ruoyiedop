package com.ruoyi.mk.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.annotation.DataScope;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.MkAftersale;
import com.ruoyi.mk.mapper.MkAftersaleMapper;
import com.ruoyi.mk.service.IMkAftersaleService;
import com.ruoyi.mk.service.IMkNumberRuleService;

/**
 * 售后管理Service业务层处理
 *
 * @author ruoyi
 */
@Service
public class MkAftersaleServiceImpl implements IMkAftersaleService
{
    @Autowired
    private MkAftersaleMapper mkAftersaleMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    @DataScope(deptAlias = "mk_aftersale")
    public List<MkAftersale> selectAftersaleList(MkAftersale aftersale)
    {
        return mkAftersaleMapper.selectAftersaleList(aftersale);
    }

    @Override
    public MkAftersale selectAftersaleById(Long aftersaleId)
    {
        return mkAftersaleMapper.selectAftersaleById(aftersaleId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertAftersale(MkAftersale aftersale)
    {
        if (StringUtils.isEmpty(aftersale.getAftersaleNo()))
        {
            aftersale.setAftersaleNo(mkNumberRuleService.generateNumber("mk_aftersale"));
        }
        if (aftersale.getAftersaleStatus() == null)
        {
            aftersale.setAftersaleStatus("0");
        }
        aftersale.setCreateBy(SecurityUtils.getUsername());
        return mkAftersaleMapper.insertAftersale(aftersale);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateAftersale(MkAftersale aftersale)
    {
        aftersale.setUpdateBy(SecurityUtils.getUsername());
        return mkAftersaleMapper.updateAftersale(aftersale);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteAftersaleByIds(Long[] aftersaleIds)
    {
        return mkAftersaleMapper.deleteAftersaleByIds(aftersaleIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int acceptAftersale(Long aftersaleId)
    {
        MkAftersale existing = mkAftersaleMapper.selectAftersaleById(aftersaleId);
        if (existing == null)
        {
            throw new ServiceException("售后单不存在");
        }
        if (!"0".equals(existing.getAftersaleStatus()))
        {
            throw new ServiceException("当前状态不允许受理，需为「已登记」");
        }
        MkAftersale update = new MkAftersale();
        update.setAftersaleId(aftersaleId);
        update.setAftersaleStatus("1");
        return mkAftersaleMapper.updateAftersale(update);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int completeAftersale(MkAftersale aftersale)
    {
        if (aftersale.getAftersaleId() == null)
        {
            throw new ServiceException("售后ID不能为空");
        }
        MkAftersale existing = mkAftersaleMapper.selectAftersaleById(aftersale.getAftersaleId());
        if (existing == null)
        {
            throw new ServiceException("售后单不存在");
        }
        if (!"1".equals(existing.getAftersaleStatus()))
        {
            throw new ServiceException("当前状态不允许完成处理，需为「处理中」");
        }
        MkAftersale update = new MkAftersale();
        update.setAftersaleId(aftersale.getAftersaleId());
        update.setAftersaleStatus("2");
        update.setHandleDesc(aftersale.getHandleDesc());
        update.setHandleResult(aftersale.getHandleResult());
        update.setReturnQty(aftersale.getReturnQty());
        update.setReturnAmt(aftersale.getReturnAmt());
        update.setClaimAmt(aftersale.getClaimAmt());
        update.setRemark(aftersale.getRemark());
        update.setUpdateBy(SecurityUtils.getUsername());
        return mkAftersaleMapper.updateAftersale(update);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int closeAftersale(Long aftersaleId)
    {
        MkAftersale existing = mkAftersaleMapper.selectAftersaleById(aftersaleId);
        if (existing == null)
        {
            throw new ServiceException("售后单不存在");
        }
        if (!"2".equals(existing.getAftersaleStatus()))
        {
            throw new ServiceException("当前状态不允许关闭，需为「待确认」");
        }
        MkAftersale update = new MkAftersale();
        update.setAftersaleId(aftersaleId);
        update.setAftersaleStatus("3");
        update.setCloseTime(DateUtils.getNowDate());
        update.setUpdateBy(SecurityUtils.getUsername());
        return mkAftersaleMapper.updateAftersale(update);
    }
}
