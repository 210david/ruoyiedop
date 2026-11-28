package com.ruoyi.mk.mapper;

import java.util.List;
import com.ruoyi.mk.domain.MkAftersale;

/**
 * 售后管理Mapper接口
 *
 * @author ruoyi
 */
public interface MkAftersaleMapper
{
    public List<MkAftersale> selectAftersaleList(MkAftersale aftersale);

    public MkAftersale selectAftersaleById(Long aftersaleId);

    public int insertAftersale(MkAftersale aftersale);

    public int updateAftersale(MkAftersale aftersale);

    public int deleteAftersaleByIds(Long[] aftersaleIds);
}
