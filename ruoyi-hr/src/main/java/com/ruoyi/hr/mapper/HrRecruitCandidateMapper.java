package com.ruoyi.hr.mapper;

import java.util.List;
import com.ruoyi.hr.domain.HrRecruitCandidate;

public interface HrRecruitCandidateMapper
{
    public HrRecruitCandidate selectHrRecruitCandidateById(Long candidateId);

    public List<HrRecruitCandidate> selectHrRecruitCandidateList(HrRecruitCandidate hrRecruitCandidate);

    public int insertHrRecruitCandidate(HrRecruitCandidate hrRecruitCandidate);

    public int updateHrRecruitCandidate(HrRecruitCandidate hrRecruitCandidate);

    public int deleteHrRecruitCandidateByIds(Long[] candidateIds);

    public int deleteHrRecruitCandidateById(Long candidateId);
}
