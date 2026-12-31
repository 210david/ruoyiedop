package com.ruoyi.aps.mapper;

import java.util.List;
import java.util.Map;
import com.ruoyi.aps.domain.ApsPlan;
import com.ruoyi.aps.domain.ApsWoProgress;

/**
 * 生产计划 Mapper 接口
 *
 * @author ruoyi
 */
public interface ApsPlanMapper
{
    public List<ApsPlan> selectPlanList(ApsPlan plan);

    public ApsPlan selectPlanById(Long planId);

    public int insertPlan(ApsPlan plan);

    public int updatePlan(ApsPlan plan);

    public int deletePlanByIds(Long[] planIds);

    /** 进度看板：按计划聚合工单完成量 */
    public List<Map<String, Object>> selectPlanProgressSummary(ApsPlan plan);
}
