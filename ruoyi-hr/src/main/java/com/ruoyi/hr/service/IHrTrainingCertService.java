package com.ruoyi.hr.service;

import java.util.List;
import com.ruoyi.hr.domain.HrTrainingCert;

public interface IHrTrainingCertService {
    public HrTrainingCert selectHrTrainingCertById(Long certId);
    public List<HrTrainingCert> selectHrTrainingCertList(HrTrainingCert hrTrainingCert);
    public int insertHrTrainingCert(HrTrainingCert hrTrainingCert);
    public int updateHrTrainingCert(HrTrainingCert hrTrainingCert);
    public int deleteHrTrainingCertByIds(Long[] certIds);
    public int deleteHrTrainingCertById(Long certId);
}
