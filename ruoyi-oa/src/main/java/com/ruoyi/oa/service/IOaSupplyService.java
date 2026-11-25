package com.ruoyi.oa.service;

import java.util.List;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.oa.domain.OaSupply;

public interface IOaSupplyService
{
    public OaSupply selectOaSupplyById(Long supplyId);

    public List<OaSupply> selectOaSupplyList(OaSupply oaSupply);

    public int insertOaSupply(OaSupply oaSupply);

    public int updateOaSupply(OaSupply oaSupply);

    public int deleteOaSupplyByIds(Long[] supplyIds);

    public AjaxResult importSupply(List<OaSupply> supplyList, boolean updateSupport, String operName);
}
