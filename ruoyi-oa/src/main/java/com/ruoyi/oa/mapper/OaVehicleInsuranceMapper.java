package com.ruoyi.oa.mapper;

import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.oa.domain.OaVehicleInsurance;

public interface OaVehicleInsuranceMapper
{
    public OaVehicleInsurance selectOaVehicleInsuranceById(@Param("insuranceId") Long insuranceId, @Param("remindDays") Integer remindDays);

    public OaVehicleInsurance selectOaVehicleInsuranceByPolicyNo(String policyNo);

    public List<OaVehicleInsurance> selectOaVehicleInsuranceList(OaVehicleInsurance oaVehicleInsurance);

    public int insertOaVehicleInsurance(OaVehicleInsurance oaVehicleInsurance);

    public int updateOaVehicleInsurance(OaVehicleInsurance oaVehicleInsurance);

    /** 按到期日期批量回写保险状态（定时任务调用） */
    public int refreshInsuranceStatus(@Param("remindDays") Integer remindDays);

    public int deleteOaVehicleInsuranceByIds(Long[] insuranceIds);

    public int deleteOaVehicleInsuranceById(Long insuranceId);
}
