package com.ruoyi.hr.service;

import java.util.List;
import com.ruoyi.hr.domain.HrRecruitCandidate;

public interface IHrRecruitCandidateService
{
    public HrRecruitCandidate selectHrRecruitCandidateById(Long candidateId);

    public List<HrRecruitCandidate> selectHrRecruitCandidateList(HrRecruitCandidate hrRecruitCandidate);

    public int insertHrRecruitCandidate(HrRecruitCandidate hrRecruitCandidate);

    public int updateHrRecruitCandidate(HrRecruitCandidate hrRecruitCandidate);

    public int deleteHrRecruitCandidateByIds(Long[] candidateIds);
}
