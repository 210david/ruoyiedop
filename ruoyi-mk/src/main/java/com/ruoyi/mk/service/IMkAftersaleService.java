package com.ruoyi.mk.service;

import java.util.List;
import com.ruoyi.mk.domain.MkAftersale;

/**
 * 售后管理Service接口
 *
 * @author ruoyi
 */
public interface IMkAftersaleService
{
    public List<MkAftersale> selectAftersaleList(MkAftersale aftersale);

    public MkAftersale selectAftersaleById(Long aftersaleId);

    public int insertAftersale(MkAftersale aftersale);

    public int updateAftersale(MkAftersale aftersale);

    public int deleteAftersaleByIds(Long[] aftersaleIds);

    public int acceptAftersale(Long aftersaleId);

    public int completeAftersale(MkAftersale aftersale);

    public int closeAftersale(Long aftersaleId);
}
