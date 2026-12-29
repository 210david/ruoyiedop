package com.ruoyi.aps.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.aps.domain.ApsPlan;
import com.ruoyi.aps.domain.ApsWorkOrder;

/**
 * 生产计划 Service 接口
 *
 * @author ruoyi
 */
public interface IApsPlanService
{
    public List<ApsPlan> selectPlanList(ApsPlan plan);

    public ApsPlan selectPlanById(Long planId);

    public int insertPlan(ApsPlan plan);

    public int updatePlan(ApsPlan plan);

    /** 计划下发（生成 APS 生产工单，自动引用生效工艺；已下发计划重复下发提示先取消或修改） */
    public ApsWorkOrder issuePlan(Long planId);

    /** 计划取消（编制中/已下发可取消，联动关闭未开工工单） */
    public int cancelPlan(Long planId, String reason);

    public int deletePlanByIds(Long[] planIds);

    /** 进度看板：按计划聚合 */
    public List<Map<String, Object>> selectPlanProgressSummary(ApsPlan plan);
}
