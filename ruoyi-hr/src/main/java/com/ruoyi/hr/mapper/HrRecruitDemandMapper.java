package com.ruoyi.hr.mapper;

import java.util.List;
import com.ruoyi.hr.domain.HrRecruitDemand;

public interface HrRecruitDemandMapper
{
    public HrRecruitDemand selectHrRecruitDemandById(Long demandId);

    public List<HrRecruitDemand> selectHrRecruitDemandList(HrRecruitDemand hrRecruitDemand);

    public int insertHrRecruitDemand(HrRecruitDemand hrRecruitDemand);

    public int updateHrRecruitDemand(HrRecruitDemand hrRecruitDemand);

    public int deleteHrRecruitDemandByIds(Long[] demandIds);

    public int deleteHrRecruitDemandById(Long demandId);
}
