package com.ruoyi.hr.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.hr.domain.HrRecruitDemand;
import com.ruoyi.hr.mapper.HrRecruitDemandMapper;
import com.ruoyi.hr.service.IHrRecruitDemandService;
import com.ruoyi.mk.service.IMkNumberRuleService;

@Service
public class HrRecruitDemandServiceImpl implements IHrRecruitDemandService
{
    @Autowired
    private HrRecruitDemandMapper hrRecruitDemandMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public HrRecruitDemand selectHrRecruitDemandById(Long demandId) { return hrRecruitDemandMapper.selectHrRecruitDemandById(demandId); }

    @Override
    public List<HrRecruitDemand> selectHrRecruitDemandList(HrRecruitDemand hrRecruitDemand) { return hrRecruitDemandMapper.selectHrRecruitDemandList(hrRecruitDemand); }

    @Override
    public int insertHrRecruitDemand(HrRecruitDemand hrRecruitDemand)
    {
        if (StringUtils.isEmpty(hrRecruitDemand.getDemandCode()))
        {
            hrRecruitDemand.setDemandCode(mkNumberRuleService.generateNumber("hr_recruit_demand"));
        }
        if (hrRecruitDemand.getHeadcount() == null) { hrRecruitDemand.setHeadcount(1); }
        if (StringUtils.isEmpty(hrRecruitDemand.getStatus())) { hrRecruitDemand.setStatus("0"); }
        return hrRecruitDemandMapper.insertHrRecruitDemand(hrRecruitDemand);
    }

    @Override
    public int updateHrRecruitDemand(HrRecruitDemand hrRecruitDemand) { return hrRecruitDemandMapper.updateHrRecruitDemand(hrRecruitDemand); }

    @Override
    public int deleteHrRecruitDemandByIds(Long[] demandIds) { return hrRecruitDemandMapper.deleteHrRecruitDemandByIds(demandIds); }
}
