package com.ruoyi.hr.service;

import java.util.List;
import com.ruoyi.hr.domain.HrTrainingPlan;

public interface IHrTrainingPlanService {
    public HrTrainingPlan selectHrTrainingPlanById(Long planId);
    public List<HrTrainingPlan> selectHrTrainingPlanList(HrTrainingPlan hrTrainingPlan);
    public int insertHrTrainingPlan(HrTrainingPlan hrTrainingPlan);
    public int updateHrTrainingPlan(HrTrainingPlan hrTrainingPlan);
    public int deleteHrTrainingPlanByIds(Long[] planIds);
    public int deleteHrTrainingPlanById(Long planId);

    /** 开始执行培训计划：待执行(0) → 执行中(1) */
    public int startPlan(Long planId);

    /** 完成培训计划：执行中(1) → 已完成(2) */
    public int completePlan(Long planId);

    /** 取消培训计划：待执行(0)/执行中(1) → 已取消(3) */
    public int cancelPlan(Long planId);

    /** 统计计划关联的培训记录数 */
    public int countRecordsByPlanId(Long planId);

    /** 统计计划关联的参训人员数 */
    public int countAttendeesByPlanId(Long planId);
}