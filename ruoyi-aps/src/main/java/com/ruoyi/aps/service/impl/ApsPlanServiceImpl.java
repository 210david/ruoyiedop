package com.ruoyi.aps.service.impl;

import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.annotation.DataScope;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.aps.domain.ApsChangeLog;
import com.ruoyi.aps.domain.ApsDemand;
import com.ruoyi.aps.domain.ApsPlan;
import com.ruoyi.aps.domain.ApsWorkOrder;
import com.ruoyi.aps.mapper.ApsChangeLogMapper;
import com.ruoyi.aps.mapper.ApsDemandMapper;
import com.ruoyi.aps.mapper.ApsPlanMapper;
import com.ruoyi.aps.mapper.ApsWorkOrderMapper;
import com.ruoyi.aps.service.IApsPlanService;
import com.ruoyi.aps.service.IApsWorkOrderService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mms.domain.MmsWorkOrder;
import com.ruoyi.mms.service.IMmsWorkOrderService;
import com.ruoyi.pdm.domain.PdmCraft;
import com.ruoyi.pdm.service.IPdmCraftService;

/**
 * 生产计划 Service 实现
 *
 * 下发逻辑：计划一键生成 APS 生产工单，工单按产品编码自动引用 pdm 生效工艺并快照版本号；
 * 变更写 aps_change_log 留痕（生产、仓储、采购岗位通知经消息中心待办推送）。
 *
 * @author ruoyi
 */
@Service
public class ApsPlanServiceImpl implements IApsPlanService
{
    @Autowired
    private ApsPlanMapper planMapper;

    @Autowired
    private ApsDemandMapper demandMapper;

    @Autowired
    private ApsWorkOrderMapper woMapper;

    @Autowired
    private ApsChangeLogMapper changeLogMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private IPdmCraftService pdmCraftService;

    @Autowired
    private IMmsWorkOrderService mmsWorkOrderService;

    @Autowired
    private IApsWorkOrderService woService;

    @Autowired
    private com.ruoyi.aps.service.IApsWoMaterialService woMaterialService;

    @Autowired
    private com.ruoyi.system.utils.MessageHelper messageHelper;

    @Override
    @DataScope(deptAlias = "aps_plan")
    public List<ApsPlan> selectPlanList(ApsPlan plan)
    {
        return planMapper.selectPlanList(plan);
    }

    @Override
    public ApsPlan selectPlanById(Long planId)
    {
        return planMapper.selectPlanById(planId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertPlan(ApsPlan plan)
    {
        if (plan.getPlanQty() == null || plan.getPlanQty().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("计划数量必须大于0");
        }
        // 来源需求自动补全：订单号、客户、产品信息以需求档案为准（防止调用方漏传或传错）
        if (plan.getDemandId() != null)
        {
            ApsDemand demand = demandMapper.selectDemandById(plan.getDemandId());
            if (demand == null)
            {
                throw new ServiceException("来源需求不存在或已删除");
            }
            BigDecimal remain = (demand.getDemandQty() == null ? BigDecimal.ZERO : demand.getDemandQty())
                    .subtract(demand.getPlanedQty() == null ? BigDecimal.ZERO : demand.getPlanedQty());
            if (plan.getPlanQty().compareTo(remain) > 0)
            {
                throw new ServiceException("计划数量 " + plan.getPlanQty() + " 超过需求剩余未转数量 " + remain);
            }
            plan.setOrderId(demand.getOrderId());
            plan.setOrderNo(demand.getOrderNo());
            plan.setCustomerName(demand.getCustomerName());
            plan.setIsExport(demand.getIsExport());
            plan.setProductId(demand.getProductId());
            plan.setProductCode(demand.getProductCode());
            plan.setProductName(demand.getProductName());
            plan.setSpecModel(demand.getSpecModel());
            plan.setUnit(demand.getUnit());
        }
        else if (StringUtils.isEmpty(plan.getProductName()))
        {
            throw new ServiceException("请填写产品名称");
        }
        checkDateOrder(plan.getPlanStart(), plan.getPlanFinish());
        plan.setPlanNo(mkNumberRuleService.generateNumber("aps_plan"));
        plan.setPlanStatus("0");
        plan.setCreateBy(SecurityUtils.getUsername());
        plan.setCreateTime(DateUtils.getNowDate());
        int rows = planMapper.insertPlan(plan);
        // 来源需求联动：累计已转计划数量，转满置已转计划
        updateDemandPlaned(plan.getDemandId(), plan.getPlanQty());
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updatePlan(ApsPlan plan)
    {
        ApsPlan exist = planMapper.selectPlanById(plan.getPlanId());
        if (exist == null)
        {
            throw new ServiceException("生产计划不存在或已删除");
        }
        if (!"0".equals(exist.getPlanStatus()) && !"1".equals(exist.getPlanStatus()))
        {
            throw new ServiceException("计划【" + exist.getPlanNo() + "】当前状态不允许修改");
        }
        if (plan.getPlanQty() != null && plan.getPlanQty().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("计划数量必须大于0");
        }
        checkDateOrder(plan.getPlanStart(), plan.getPlanFinish());
        // 编号与来源需求不允许修改
        plan.setPlanNo(null);
        plan.setDemandId(null);
        plan.setUpdateBy(SecurityUtils.getUsername());
        int rows = planMapper.updatePlan(plan);
        recordChange("1", exist.getPlanId(), exist.getPlanNo(), "1", describePlan(exist), describePlan(planMapper.selectPlanById(plan.getPlanId())),
                plan.getRemark());
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ApsWorkOrder issuePlan(Long planId)
    {
        ApsPlan plan = planMapper.selectPlanById(planId);
        if (plan == null)
        {
            throw new ServiceException("生产计划不存在或已删除");
        }
        if (!"0".equals(plan.getPlanStatus()))
        {
            throw new ServiceException("仅「编制中」计划允许下发；已下发计划如需调整请先修改计划");
        }
        if (plan.getPlanQty() == null || plan.getPlanQty().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("计划数量必须大于0");
        }
        // 按产品编码引用生效工艺（未配置工艺不阻断下发，工单工艺留空并提示）
        PdmCraft craft = null;
        if (StringUtils.isNotEmpty(plan.getProductCode()))
        {
            craft = pdmCraftService.selectEffectiveCraftByProductCode(plan.getProductCode());
        }
        ApsWorkOrder wo = new ApsWorkOrder();
        wo.setWoNo(mkNumberRuleService.generateNumber("aps_wo"));
        wo.setPlanId(plan.getPlanId());
        wo.setPlanNo(plan.getPlanNo());
        wo.setOrderId(plan.getOrderId());
        wo.setOrderNo(plan.getOrderNo());
        wo.setProductId(plan.getProductId());
        wo.setProductCode(plan.getProductCode());
        wo.setProductName(plan.getProductName());
        wo.setSpecModel(plan.getSpecModel());
        wo.setUnit(plan.getUnit());
        wo.setPlanQty(plan.getPlanQty());
        wo.setFinishQty(BigDecimal.ZERO);
        wo.setDefectQty(BigDecimal.ZERO);
        wo.setPlanStart(plan.getPlanStart());
        wo.setPlanFinish(plan.getPlanFinish());
        wo.setPriority(plan.getPriority());
        if (craft != null)
        {
            wo.setCraftId(craft.getCraftId());
            wo.setCraftNo(craft.getCraftNo());
            wo.setCraftVersion(craft.getVersionNo());
        }
        wo.setWoStatus("0");
        wo.setIssueBy(SecurityUtils.getUsername());
        wo.setIssueTime(DateUtils.getNowDate());
        wo.setCreateBy(SecurityUtils.getUsername());
        woMapper.insertWo(wo);
        // 计划下发自动同步生成生产管控（mms）工单并回写锚定（幂等：重复下发按 source_no 刷新；
        // 同步失败不阻断 APS 下发，工单仍可手工在 mms 创建）
        String mmsWoNo = syncWoToMms(wo, craft);
        // 工单下发自动展开物料需求并推送仓储领料待办（方案A第6条）
        woMaterialService.generateMaterialForWo(wo, SecurityUtils.getUsername());
        // 计划状态联动：已下发
        ApsPlan up = new ApsPlan();
        up.setPlanId(plan.getPlanId());
        up.setPlanStatus("1");
        up.setIssueBy(SecurityUtils.getUsername());
        up.setIssueTime(DateUtils.getNowDate());
        up.setUpdateBy(SecurityUtils.getUsername());
        planMapper.updatePlan(up);
        recordChange("2", wo.getWoId(), wo.getWoNo(), "1",
                "计划【" + plan.getPlanNo() + "】下发",
                "生成工单" + wo.getWoNo()
                        + (craft != null ? "，引用工艺" + craft.getCraftNo() + "（" + craft.getVersionNo() + "）" : "，未配置生效工艺")
                        + (mmsWoNo != null ? "，已同步生产管控工单" + mmsWoNo : "，生产管控工单同步未完成（可手工创建）"),
                "计划下发");
        return wo;
    }

    /**
     * APS 工单 → 生产管控（mms_work_order）同步：沿用 APS 工单号（AP...）作为来源标识(source_no)，
     * 幂等：已存在按来源号刷新核心字段；同步失败仅记录不阻断（返回 null）
     */
    private String syncWoToMms(ApsWorkOrder wo, PdmCraft craft)
    {
        try
        {
            MmsWorkOrder existing = mmsWorkOrderService.selectWorkOrderBySourceNo(wo.getWoNo());
            MmsWorkOrder mms = new MmsWorkOrder();
            mms.setSourceNo(wo.getWoNo());
            mms.setSourceType("3"); // 手工创建来源校验最宽松；来源编号已标识 APS 下发
            mms.setOrderType("0");  // 生产工单
            mms.setDemandNo(wo.getPlanNo());
            mms.setProductId(wo.getProductId());
            mms.setProductCode(wo.getProductCode());
            mms.setProductName(wo.getProductName());
            mms.setSpecModel(wo.getSpecModel());
            mms.setUnit(wo.getUnit());
            mms.setPlanQty(wo.getPlanQty());
            mms.setPlanStart(wo.getPlanStart() != null ? new java.sql.Timestamp(wo.getPlanStart().getTime()) : null);
            mms.setPlanFinish(wo.getPlanFinish() != null ? new java.sql.Timestamp(wo.getPlanFinish().getTime() + 23 * 3600000L + 59 * 60000L + 59000L) : null);
            mms.setPriority(wo.getPriority());
            mms.setRemark("计划排程下发：" + wo.getWoNo() + "（生产计划 " + wo.getPlanNo() + " 同步）");
            if (craft != null)
            {
                // 工艺引用快照进备注，路线由 mms 排产时按产品取用
                mms.setRemark(mms.getRemark() + "；生效工艺 " + craft.getCraftNo() + "（" + craft.getVersionNo() + "）");
            }
            Long mmsWoId;
            if (existing != null)
            {
                // 重复下发：刷新核心字段，保留原工单号与状态
                mms.setWorkOrderId(existing.getWorkOrderId());
                mms.setWorkOrderNo(existing.getWorkOrderNo());
                mms.setStatus(existing.getStatus());
                mms.setFinishedQty(existing.getFinishedQty());
                mms.setQualifiedQty(existing.getQualifiedQty());
                mms.setDefectQty(existing.getDefectQty());
                mms.setUpdateBy(SecurityUtils.getUsername());
                mms.setUpdateTime(DateUtils.getNowDate());
                mmsWorkOrderService.updateWorkOrder(mms);
                mmsWoId = existing.getWorkOrderId();
            }
            else
            {
                mms.setStatus("0"); // mms 草稿，由生产管控走下达/排产流程
                mms.setCreateBy(SecurityUtils.getUsername());
                mms.setCreateTime(DateUtils.getNowDate());
                mmsWorkOrderService.insertWorkOrder(mms);
                mmsWoId = mms.getWorkOrderId();
            }
            // 回写锚定到 APS 工单（幂等）
            ApsWorkOrder mark = new ApsWorkOrder();
            mark.setWoId(wo.getWoId());
            mark.setMmsWoId(mmsWoId);
            mark.setMmsWoNo(mms.getWorkOrderNo() != null ? mms.getWorkOrderNo() : existing != null ? existing.getWorkOrderNo() : null);
            woMapper.updateWo(mark);
            return mark.getMmsWoNo();
        }
        catch (Exception e)
        {
            // 同步失败不阻断 APS 下发：mms 侧可手工创建，错误留痕
            org.slf4j.LoggerFactory.getLogger(ApsPlanServiceImpl.class)
                    .error("APS工单{}同步MMS失败：{}", wo.getWoNo(), e.getMessage(), e);
            return null;
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int cancelPlan(Long planId, String reason)
    {
        ApsPlan plan = planMapper.selectPlanById(planId);
        if (plan == null)
        {
            throw new ServiceException("生产计划不存在或已删除");
        }
        if (!"0".equals(plan.getPlanStatus()) && !"1".equals(plan.getPlanStatus()))
        {
            throw new ServiceException("仅「编制中/已下发」计划允许取消");
        }
        // 已下发的联动关闭未开工工单（执行中/已完成工单不动）
        if ("1".equals(plan.getPlanStatus()))
        {
            ApsWorkOrder q = new ApsWorkOrder();
            q.setPlanNo(plan.getPlanNo());
            List<ApsWorkOrder> wos = woMapper.selectWoList(q);
            if (wos != null)
            {
                for (ApsWorkOrder wo : wos)
                {
                    if ("0".equals(wo.getWoStatus()))
                    {
                        woService.closeWo(wo.getWoId(), "计划【" + plan.getPlanNo() + "】取消联动关闭" + (StringUtils.isNotEmpty(reason) ? "：" + reason : ""));
                    }
                }
            }
        }
        ApsPlan up = new ApsPlan();
        up.setPlanId(planId);
        up.setPlanStatus("4");
        up.setRemark(reason);
        up.setUpdateBy(SecurityUtils.getUsername());
        int rows = planMapper.updatePlan(up);
        recordChange("1", plan.getPlanId(), plan.getPlanNo(), "4",
                "状态：" + plan.getPlanStatus(), "状态：4（已取消）", reason);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePlanByIds(Long[] planIds)
    {
        for (Long planId : planIds)
        {
            ApsPlan exist = planMapper.selectPlanById(planId);
            if (exist != null && !"0".equals(exist.getPlanStatus()) && !"4".equals(exist.getPlanStatus()))
            {
                throw new ServiceException("计划【" + exist.getPlanNo() + "】已下发/执行中/已完成，不允许删除；如需终止请先取消");
            }
        }
        return planMapper.deletePlanByIds(planIds);
    }

    @Override
    public List<Map<String, Object>> selectPlanProgressSummary(ApsPlan plan)
    {
        return planMapper.selectPlanProgressSummary(plan);
    }

    /** 来源需求累计已转计划数量并联动状态 */
    private void updateDemandPlaned(Long demandId, BigDecimal planQty)
    {
        if (demandId == null)
        {
            return;
        }
        ApsDemand demand = demandMapper.selectDemandById(demandId);
        if (demand == null)
        {
            return;
        }
        BigDecimal planed = demand.getPlanedQty() == null ? BigDecimal.ZERO : demand.getPlanedQty();
        planed = planed.add(planQty == null ? BigDecimal.ZERO : planQty);
        ApsDemand up = new ApsDemand();
        up.setDemandId(demandId);
        up.setPlanedQty(planed);
        if (planed.compareTo(demand.getDemandQty() == null ? BigDecimal.ZERO : demand.getDemandQty()) >= 0)
        {
            up.setDemandStatus("1");
        }
        up.setUpdateBy(SecurityUtils.getUsername());
        demandMapper.updateDemand(up);
    }

    /** 变更留痕 + 待办推送（方案A第3条：变更自动通知生产、仓储、采购岗位） */
    private void recordChange(String bizType, Long bizId, String bizNo, String changeType, String before, String after, String reason)
    {
        ApsChangeLog log = new ApsChangeLog();
        log.setBizType(bizType);
        log.setBizId(bizId);
        log.setBizNo(bizNo);
        log.setChangeType(changeType);
        log.setChangeBefore(before);
        log.setChangeAfter(after);
        log.setChangeReason(reason);
        log.setCreateBy(SecurityUtils.getUsername());
        changeLogMapper.insertChangeLog(log);
        // 站内待办推送（消息中心，bizSource=aps，跳转变更记录页）
        try
        {
            String bizLabel = "1".equals(bizType) ? "生产计划" : "生产工单";
            String typeLabel = "4".equals(changeType) ? "取消/关闭" : "调整";
            messageHelper.sendMessage(bizLabel + typeLabel + "通知：" + bizNo,
                    bizLabel + "【" + bizNo + "】发生" + typeLabel
                            + (StringUtils.isNotEmpty(reason) ? "，原因：" + reason : "")
                            + "；" + (before != null && !before.isEmpty() ? "变更前：" + before + "；" : "")
                            + (after != null && !after.isEmpty() ? "变更后：" + after : ""),
                    "4", "2", "aps", bizId, "/aps/change", null, null, "变更记录");
        }
        catch (Exception ignore)
        {
            // 消息推送失败不阻断业务
        }
    }

    private void checkDateOrder(Date start, Date finish)
    {
        if (start != null && finish != null && !finish.after(start))
        {
            throw new ServiceException("计划完工日期必须晚于计划开始日期");
        }
    }

    private String describePlan(ApsPlan p)
    {
        if (p == null)
        {
            return "";
        }
        return "数量" + p.getPlanQty() + "，开始" + p.getPlanStart() + "，完工" + p.getPlanFinish() + "，优先级" + p.getPriority();
    }
}
