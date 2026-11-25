package com.ruoyi.hr.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.hr.domain.HrTrainingCert;
import com.ruoyi.hr.mapper.HrTrainingCertMapper;
import com.ruoyi.hr.service.IHrTrainingCertService;

@Service
public class HrTrainingCertServiceImpl implements IHrTrainingCertService
{
    @Autowired
    private HrTrainingCertMapper hrTrainingCertMapper;

    @Override
    public HrTrainingCert selectHrTrainingCertById(Long certId) { return hrTrainingCertMapper.selectHrTrainingCertById(certId); }

    @Override
    public List<HrTrainingCert> selectHrTrainingCertList(HrTrainingCert hrTrainingCert) { return hrTrainingCertMapper.selectHrTrainingCertList(hrTrainingCert); }

    @Override
    public int insertHrTrainingCert(HrTrainingCert hrTrainingCert) { return hrTrainingCertMapper.insertHrTrainingCert(hrTrainingCert); }

    @Override
    public int updateHrTrainingCert(HrTrainingCert hrTrainingCert) { return hrTrainingCertMapper.updateHrTrainingCert(hrTrainingCert); }

    @Override
    public int deleteHrTrainingCertByIds(Long[] certIds) { return hrTrainingCertMapper.deleteHrTrainingCertByIds(certIds); }

    @Override
    public int deleteHrTrainingCertById(Long certId) { return hrTrainingCertMapper.deleteHrTrainingCertById(certId); }
}
