package com.ruoyi.hr.mapper;

import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.hr.domain.HrTrainingCert;

public interface HrTrainingCertMapper {
    public HrTrainingCert selectHrTrainingCertById(Long certId);
    public List<HrTrainingCert> selectHrTrainingCertList(HrTrainingCert hrTrainingCert);
    public int insertHrTrainingCert(HrTrainingCert hrTrainingCert);
    public int updateHrTrainingCert(HrTrainingCert hrTrainingCert);
    public int deleteHrTrainingCertByIds(Long[] certIds);
    public int deleteHrTrainingCertById(Long certId);
    /** 查询是否已存在相同培训记录+用户的证书 */
    public HrTrainingCert selectByRecordIdAndUserId(@Param("recordId") Long recordId, @Param("userId") Long userId);
}
