package com.ruoyi.hr.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.hr.domain.HrRecruitCandidate;
import com.ruoyi.hr.mapper.HrRecruitCandidateMapper;
import com.ruoyi.hr.service.IHrRecruitCandidateService;
import com.ruoyi.mk.service.IMkNumberRuleService;

@Service
public class HrRecruitCandidateServiceImpl implements IHrRecruitCandidateService
{
    @Autowired
    private HrRecruitCandidateMapper hrRecruitCandidateMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public HrRecruitCandidate selectHrRecruitCandidateById(Long candidateId) { return hrRecruitCandidateMapper.selectHrRecruitCandidateById(candidateId); }

    @Override
    public List<HrRecruitCandidate> selectHrRecruitCandidateList(HrRecruitCandidate hrRecruitCandidate) { return hrRecruitCandidateMapper.selectHrRecruitCandidateList(hrRecruitCandidate); }

    @Override
    public int insertHrRecruitCandidate(HrRecruitCandidate hrRecruitCandidate)
    {
        if (StringUtils.isEmpty(hrRecruitCandidate.getCandidateCode()))
        {
            hrRecruitCandidate.setCandidateCode(mkNumberRuleService.generateNumber("hr_recruit_candidate"));
        }
        if (StringUtils.isEmpty(hrRecruitCandidate.getStatus())) { hrRecruitCandidate.setStatus("0"); }
        return hrRecruitCandidateMapper.insertHrRecruitCandidate(hrRecruitCandidate);
    }

    @Override
    public int updateHrRecruitCandidate(HrRecruitCandidate hrRecruitCandidate) { return hrRecruitCandidateMapper.updateHrRecruitCandidate(hrRecruitCandidate); }

    @Override
    public int deleteHrRecruitCandidateByIds(Long[] candidateIds) { return hrRecruitCandidateMapper.deleteHrRecruitCandidateByIds(candidateIds); }
}
