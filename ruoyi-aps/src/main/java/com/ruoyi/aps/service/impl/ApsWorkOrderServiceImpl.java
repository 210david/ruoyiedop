package com.ruoyi.aps.service.impl;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Date;
import java.util.HashMap;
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
import com.ruoyi.aps.domain.ApsWorkOrder;
import com.ruoyi.aps.domain.ApsWoProgress;
import com.ruoyi.aps.mapper.ApsChangeLogMapper;
import com.ruoyi.aps.mapper.ApsWorkOrderMapper;
import com.ruoyi.aps.service.IApsWorkOrderService;

/**
 * 生产工单 Service 实现
 *
 * 进度回传统一入口（开放接口/手工）：累计完成量与不合格量；
 * 首次回传写实际开工；累计合格量达到工单数量时自动完工并联动计划执行中/已完成。
 *
 * @author ruoyi
 */
@Service
public class ApsWorkOrderServiceImpl implements IApsWorkOrderService
{
    @Autowired
    private ApsWorkOrderMapper woMapper;

    @Autowired
    private ApsChangeLogMapper changeLogMapper;

    @Autowired
    private com.ruoyi.aps.mapper.ApsPlanMapper planMapper;

    @Override
    @DataScope(deptAlias = "aps_work_order")
    public List<ApsWorkOrder> selectWoList(ApsWorkOrder wo)
    {
        return woMapper.selectWoList(wo);
    }

    @Override
    public ApsWorkOrder selectWoById(Long woId)
    {
        return woMapper.selectWoById(woId);
    }

    @Override
    public Map<String, Object> trackByOrderNo(String orderNo)
    {
        List<ApsWorkOrder> wos = woMapper.selectWoByOrderNo(orderNo);
        Map<String, Object> result = new HashMap<>();
        BigDecimal planQty = BigDecimal.ZERO;
        BigDecimal finishQty = BigDecimal.ZERO;
        BigDecimal defectQty = BigDecimal.ZERO;
        for (ApsWorkOrder wo : wos)
        {
            if (wo.getPlanQty() != null)
            {
                planQty = planQty.add(wo.getPlanQty());
            }
            if (wo.getFinishQty() != null)
            {
                finishQty = finishQty.add(wo.getFinishQty());
            }
            if (wo.getDefectQty() != null)
            {
                defectQty = defectQty.add(wo.getDefectQty());
            }
        }
        result.put("orderNo", orderNo);
        result.put("workOrders", wos);
        result.put("planQty", planQty);
        result.put("finishQty", finishQty);
        result.put("defectQty", defectQty);
        BigDecimal rate = BigDecimal.ZERO;
        if (planQty.compareTo(BigDecimal.ZERO) > 0)
        {
            rate = finishQty.multiply(new BigDecimal(100)).divide(planQty, 1, BigDecimal.ROUND_HALF_UP);
        }
        result.put("progressRate", rate);
        // 预计完工：取各工单计划完工日期最大值
        Date expect = null;
        for (ApsWorkOrder wo : wos)
        {
            if (wo.getPlanFinish() != null && (expect == null || wo.getPlanFinish().after(expect)))
            {
                expect = wo.getPlanFinish();
            }
        }
        result.put("expectFinish", expect);
        return result;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertWo(ApsWorkOrder wo)
    {
        throw new ServiceException("工单由计划下发生成，手工建单请走计划流程；如需补录请联系管理员");
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateWo(ApsWorkOrder wo)
    {
        ApsWorkOrder exist = woMapper.selectWoById(wo.getWoId());
        if (exist == null)
        {
            throw new ServiceException("生产工单不存在或已删除");
        }
        if ("2".equals(exist.getWoStatus()) || "3".equals(exist.getWoStatus()) || "4".equals(exist.getWoStatus()))
        {
            throw new ServiceException("工单【" + exist.getWoNo() + "】已完成/已关闭/已作废，不允许修改");
        }
        if (wo.getPlanQty() != null && wo.getPlanQty().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("工单数量必须大于0");
        }
        wo.setWoNo(null);
        wo.setUpdateBy(SecurityUtils.getUsername());
        int rows = woMapper.updateWo(wo);
        recordChange(exist.getWoId(), exist.getWoNo(), "1", "工单调整", "", "", wo.getRemark());
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int closeWo(Long woId, String reason)
    {
        ApsWorkOrder exist = woMapper.selectWoById(woId);
        if (exist == null)
        {
            throw new ServiceException("生产工单不存在或已删除");
        }
        if (!"0".equals(exist.getWoStatus()) && !"1".equals(exist.getWoStatus()))
        {
            throw new ServiceException("仅「已下发/执行中」工单允许关闭");
        }
        ApsWorkOrder up = new ApsWorkOrder();
        up.setWoId(woId);
        up.setWoStatus("3");
        up.setCloseReason(reason);
        up.setUpdateBy(SecurityUtils.getUsername());
        int rows = woMapper.updateWo(up);
        recordChange(woId, exist.getWoNo(), "4", "工单关闭", "状态：" + exist.getWoStatus(), "状态：3（已关闭）", reason);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int voidWo(Long woId, String reason)
    {
        ApsWorkOrder exist = woMapper.selectWoById(woId);
        if (exist == null)
        {
            throw new ServiceException("生产工单不存在或已删除");
        }
        if (!"0".equals(exist.getWoStatus()))
        {
            throw new ServiceException("仅「已下发」未开工工单允许作废");
        }
        ApsWorkOrder up = new ApsWorkOrder();
        up.setWoId(woId);
        up.setWoStatus("4");
        up.setCloseReason(reason);
        up.setUpdateBy(SecurityUtils.getUsername());
        int rows = woMapper.updateWo(up);
        recordChange(woId, exist.getWoNo(), "4", "工单作废", "状态：" + exist.getWoStatus(), "状态：4（已作废）", reason);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteWoByIds(Long[] woIds)
    {
        for (Long woId : woIds)
        {
            ApsWorkOrder exist = woMapper.selectWoById(woId);
            if (exist != null && !"0".equals(exist.getWoStatus()))
            {
                throw new ServiceException("工单【" + exist.getWoNo() + "】已开工/已完工/已关闭/已作废，不允许删除");
            }
        }
        return woMapper.deleteWoByIds(woIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int reportProgress(ApsWoProgress progress)
    {
        ApsWorkOrder wo = woMapper.selectWoById(progress.getWoId());
        if (wo == null)
        {
            throw new ServiceException("生产工单不存在或已删除");
        }
        if ("3".equals(wo.getWoStatus()) || "4".equals(wo.getWoStatus()))
        {
            throw new ServiceException("工单【" + wo.getWoNo() + "】已关闭/已作废，不允许报工");
        }
        if (progress.getReportQty() == null || progress.getReportQty().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("本次报工合格数量必须大于0");
        }
        if (progress.getDefectQty() == null)
        {
            progress.setDefectQty(BigDecimal.ZERO);
        }
        // 不合格数量逻辑校验：不合格与合格之和不得超过工单未完成量（超出则阻断）
        Map<String, Object> sum = woMapper.selectProgressSumByWoId(wo.getWoId());
        BigDecimal reported = toBigDecimal(sum == null ? null : sum.get("reportQty"))
                .add(toBigDecimal(sum == null ? null : sum.get("defectQty")));
        BigDecimal total = reported.add(progress.getReportQty()).add(progress.getDefectQty());
        if (wo.getPlanQty() != null && total.compareTo(wo.getPlanQty()) > 0)
        {
            throw new ServiceException("累计报工数量（含本次）" + total + " 超过工单数量 " + wo.getPlanQty() + "，请核对报工数量");
        }
        progress.setWoNo(wo.getWoNo());
        progress.setReportTime(DateUtils.getNowDate());
        progress.setReportBy(StringUtils.isNotEmpty(progress.getReportBy()) ? progress.getReportBy() : currentOperator());
        progress.setSource(StringUtils.isNotEmpty(progress.getSource()) ? progress.getSource() : "openapi");
        progress.setCreateBy(progress.getReportBy());
        woMapper.insertProgress(progress);
        // 累计更新工单
        ApsWorkOrder up = new ApsWorkOrder();
        up.setWoId(wo.getWoId());
        up.setFinishQty(toBigDecimal(sum == null ? null : sum.get("reportQty")).add(progress.getReportQty()));
        up.setDefectQty(toBigDecimal(sum == null ? null : sum.get("defectQty")).add(progress.getDefectQty()));
        if (wo.getActualStart() == null)
        {
            up.setActualStart(DateUtils.getNowDate());
        }
        boolean finished = wo.getPlanQty() != null
                && up.getFinishQty().add(up.getDefectQty()).compareTo(wo.getPlanQty()) >= 0;
        if (finished)
        {
            up.setWoStatus("2");
            up.setActualFinish(DateUtils.getNowDate());
        }
        else if (!"1".equals(wo.getWoStatus()))
        {
            up.setWoStatus("1");
        }
        woMapper.updateWo(up);
        // 联动计划状态：执行中/已完成
        if (wo.getPlanId() != null)
        {
            com.ruoyi.aps.domain.ApsPlan pUp = new com.ruoyi.aps.domain.ApsPlan();
            pUp.setPlanId(wo.getPlanId());
            pUp.setPlanStatus(finished ? "3" : "2");
            pUp.setUpdateBy(progress.getReportBy());
            planMapper.updatePlan(pUp);
        }
        recordChange(wo.getWoId(), wo.getWoNo(), "1", "进度回传",
                "累计完成 " + wo.getFinishQty(), "累计完成 " + up.getFinishQty(),
                progress.getProcessName() + " 报工 " + progress.getReportQty());
        return 1;
    }

    @Override
    public List<ApsWoProgress> selectProgressByWoId(Long woId)
    {
        return woMapper.selectProgressByWoId(woId);
    }

    @Override
    public List<Map<String, Object>> selectProcessProgress(Long woId)
    {
        return woMapper.selectProcessProgressByWoId(woId);
    }

    /** 变更留痕 */
    private void recordChange(Long woId, String woNo, String changeType, String label, String before, String after, String reason)
    {
        ApsChangeLog log = new ApsChangeLog();
        log.setBizType("2");
        log.setBizId(woId);
        log.setBizNo(woNo);
        log.setChangeType(changeType);
        log.setChangeBefore(before);
        log.setChangeAfter(after);
        log.setChangeReason(reason);
        log.setCreateBy(currentOperator());
        changeLogMapper.insertChangeLog(log);
    }

    /** 当前操作人（开放接口无会话时降级为 system） */
    private String currentOperator()
    {
        try
        {
            return SecurityUtils.getUsername();
        }
        catch (Exception e)
        {
            return "system";
        }
    }

    private BigDecimal toBigDecimal(Object v)
    {
        if (v == null)
        {
            return BigDecimal.ZERO;
        }
        if (v instanceof BigDecimal)
        {
            return (BigDecimal) v;
        }
        return new BigDecimal(v.toString());
    }
}
