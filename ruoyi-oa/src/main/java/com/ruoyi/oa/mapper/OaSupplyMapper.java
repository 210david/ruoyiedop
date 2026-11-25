package com.ruoyi.oa.mapper;

import java.util.List;
import com.ruoyi.oa.domain.OaSupply;

public interface OaSupplyMapper
{
    public OaSupply selectOaSupplyById(Long supplyId);

    public OaSupply selectOaSupplyByCode(String supplyCode);

    public List<OaSupply> selectOaSupplyList(OaSupply oaSupply);

    public int insertOaSupply(OaSupply oaSupply);

    public int updateOaSupply(OaSupply oaSupply);

    public int deleteOaSupplyByIds(Long[] supplyIds);

    public int deleteOaSupplyById(Long supplyId);
}
