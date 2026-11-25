package com.ruoyi.hr.service.impl;

import com.ruoyi.common.annotation.DataScope;
import java.util.HashMap;
import java.util.Map;


import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.hr.domain.HrTrainingPlan;
import com.ruoyi.hr.mapper.HrTrainingPlanMapper;
import com.ruoyi.hr.service.IHrTrainingPlanService;

@Service
public class HrTrainingPlanServiceImpl implements IHrTrainingPlanService
{
    @Autowired
    private HrTrainingPlanMapper hrTrainingPlanMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public HrTrainingPlan selectHrTrainingPlanById(Long planId) { return hrTrainingPlanMapper.selectHrTrainingPlanById(planId); }

    @Override
    @DataScope(deptAlias = "hr_training_plan")
    public List<HrTrainingPlan> selectHrTrainingPlanList(HrTrainingPlan hrTrainingPlan) { return hrTrainingPlanMapper.selectHrTrainingPlanList(hrTrainingPlan); }

    @Override
    public int insertHrTrainingPlan(HrTrainingPlan hrTrainingPlan) {
        if (StringUtils.isEmpty(hrTrainingPlan.getPlanCode())) {
            Map<String, String> params = new HashMap<>();
        if (StringUtils.isNotEmpty(hrTrainingPlan.getPlanType())) { params.put("planType", hrTrainingPlan.getPlanType()); }
        hrTrainingPlan.setPlanCode(mkNumberRuleService.generateNumber("hr_training_plan", params));
        }
        return hrTrainingPlanMapper.insertHrTrainingPlan(hrTrainingPlan); }

    @Override
    public int updateHrTrainingPlan(HrTrainingPlan hrTrainingPlan) {
        // 通用编辑不允许直接修改状态，状态流转只能通过开始/完成/取消专用接口
        hrTrainingPlan.setPlanStatus(null);
        return hrTrainingPlanMapper.updateHrTrainingPlan(hrTrainingPlan); }

    @Override
    public int deleteHrTrainingPlanByIds(Long[] planIds) { return hrTrainingPlanMapper.deleteHrTrainingPlanByIds(planIds); }

    @Override
    public int deleteHrTrainingPlanById(Long planId) { return hrTrainingPlanMapper.deleteHrTrainingPlanById(planId); }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int startPlan(Long planId)
    {
        HrTrainingPlan plan = hrTrainingPlanMapper.selectHrTrainingPlanById(planId);
        if (plan == null)
        {
            throw new ServiceException("培训计划不存在");
        }
        if (!"0".equals(plan.getPlanStatus()))
        {
            throw new ServiceException("只有待执行状态的培训计划才能开始执行");
        }
        if (StringUtils.isEmpty(plan.getPlanName()))
        {
            throw new ServiceException("计划名称不能为空，请完善后开始执行");
        }
        return hrTrainingPlanMapper.updatePlanStatus(planId, "1", SecurityUtils.getUsername());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int completePlan(Long planId)
    {
        HrTrainingPlan plan = hrTrainingPlanMapper.selectHrTrainingPlanById(planId);
        if (plan == null)
        {
            throw new ServiceException("培训计划不存在");
        }
        if (!"1".equals(plan.getPlanStatus()))
        {
            throw new ServiceException("只有执行中状态的培训计划才能标记完成");
        }
        // ===== 完成前置校验：计划必须有实际培训记录 =====
        int recordCount = hrTrainingPlanMapper.countRecordsByPlanId(planId);
        if (recordCount == 0)
        {
            throw new ServiceException("该计划尚未关联任何培训记录，无法完成。请先新增培训记录并完成签到后再标记计划完成。");
        }
        int attendeeCount = hrTrainingPlanMapper.countAttendeesByPlanId(planId);
        if (attendeeCount == 0)
        {
            throw new ServiceException("该计划的培训记录尚无参训人员签到，无法完成。请先完成人员签到后再标记计划完成。");
        }
        return hrTrainingPlanMapper.updatePlanStatus(planId, "2", SecurityUtils.getUsername());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int cancelPlan(Long planId)
    {
        HrTrainingPlan plan = hrTrainingPlanMapper.selectHrTrainingPlanById(planId);
        if (plan == null)
        {
            throw new ServiceException("培训计划不存在");
        }
        if (!"0".equals(plan.getPlanStatus()) && !"1".equals(plan.getPlanStatus()))
        {
            throw new ServiceException("只有待执行或执行中状态的培训计划才能取消");
        }
        return hrTrainingPlanMapper.updatePlanStatus(planId, "3", SecurityUtils.getUsername());
    }

    @Override
    public int countRecordsByPlanId(Long planId)
    {
        return hrTrainingPlanMapper.countRecordsByPlanId(planId);
    }

    @Override
    public int countAttendeesByPlanId(Long planId)
    {
        return hrTrainingPlanMapper.countAttendeesByPlanId(planId);
    }
}