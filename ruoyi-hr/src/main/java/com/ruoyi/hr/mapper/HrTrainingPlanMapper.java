package com.ruoyi.hr.mapper;

import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.hr.domain.HrTrainingPlan;

public interface HrTrainingPlanMapper {
    public HrTrainingPlan selectHrTrainingPlanById(Long planId);
    public List<HrTrainingPlan> selectHrTrainingPlanList(HrTrainingPlan hrTrainingPlan);
    public int insertHrTrainingPlan(HrTrainingPlan hrTrainingPlan);
    public int updateHrTrainingPlan(HrTrainingPlan hrTrainingPlan);
    public int deleteHrTrainingPlanByIds(Long[] planIds);
    public int deleteHrTrainingPlanById(Long planId);

    public int updatePlanStatus(@Param("planId") Long planId, @Param("planStatus") String planStatus, @Param("updateBy") String updateBy);

    /** 统计计划关联的培训记录数 */
    public int countRecordsByPlanId(@Param("planId") Long planId);

    /** 统计计划关联的参训人员数 */
    public int countAttendeesByPlanId(@Param("planId") Long planId);
}