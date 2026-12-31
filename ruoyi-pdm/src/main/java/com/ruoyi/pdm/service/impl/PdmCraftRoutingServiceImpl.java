package com.ruoyi.pdm.service.impl;

import java.math.BigDecimal;
import java.util.ArrayList;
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
import com.ruoyi.mms.domain.MmsRoute;
import com.ruoyi.mms.domain.MmsRouteProcess;
import com.ruoyi.mms.service.IMmsRouteService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.pdm.domain.PdmProduct;
import com.ruoyi.pdm.domain.PdmCraft;
import com.ruoyi.pdm.domain.PdmCraftParamTemplate;
import com.ruoyi.pdm.domain.PdmCraftRouting;
import com.ruoyi.pdm.domain.PdmCraftRoutingLine;
import com.ruoyi.pdm.mapper.PdmCraftMapper;
import com.ruoyi.pdm.mapper.PdmProductMapper;
import com.ruoyi.pdm.mapper.PdmCraftRoutingMapper;
import com.ruoyi.pdm.service.IPdmCraftRoutingService;
import com.ruoyi.system.utils.MessageHelper;

/**
 * 工艺路线/参数模板/知识库 Service 实现
 *
 * @author ruoyi
 */
@Service
public class PdmCraftRoutingServiceImpl implements IPdmCraftRoutingService
{
    @Autowired
    private PdmCraftRoutingMapper routingMapper;

    @Autowired
    private PdmCraftMapper craftMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private MessageHelper messageHelper;

    @Autowired
    private IMmsRouteService mmsRouteService;

    @Autowired
    private PdmProductMapper productMapper;

    // ===== 工艺路线 =====

    @Override
    @DataScope(deptAlias = "pdm_craft_routing")
    public List<PdmCraftRouting> selectRoutingList(PdmCraftRouting routing)
    {
        return routingMapper.selectRoutingList(routing);
    }

    @Override
    public PdmCraftRouting selectRoutingById(Long routingId)
    {
        PdmCraftRouting routing = routingMapper.selectRoutingById(routingId);
        if (routing != null)
        {
            routing.setLineList(routingMapper.selectLineByRoutingId(routingId));
        }
        return routing;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertRouting(PdmCraftRouting routing)
    {
        if (StringUtils.isEmpty(routing.getRoutingName()))
        {
            throw new ServiceException("请填写路线名称");
        }
        routing.setRoutingNo(mkNumberRuleService.generateNumber("pdm_routing"));
        routing.setRoutingStatus("0");
        routing.setVersionNo(StringUtils.isEmpty(routing.getVersionNo()) ? "V1.0" : routing.getVersionNo());
        routing.setCreateBy(SecurityUtils.getUsername());
        routing.setCreateTime(DateUtils.getNowDate());
        int rows = routingMapper.insertRouting(routing);
        saveLines(routing);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateRouting(PdmCraftRouting routing)
    {
        PdmCraftRouting exist = routingMapper.selectRoutingById(routing.getRoutingId());
        if (exist == null)
        {
            throw new ServiceException("工艺路线不存在或已删除");
        }
        if ("2".equals(exist.getRoutingStatus()))
        {
            throw new ServiceException("工艺路线【" + exist.getRoutingNo() + "】已停用，不允许修改");
        }
        // 编号与关联产品不允许修改
        routing.setRoutingNo(null);
        routing.setProductId(null);
        routing.setProductCode(null);
        routing.setProductName(null);
        routing.setUpdateBy(SecurityUtils.getUsername());
        int rows = routingMapper.updateRouting(routing);
        if (routing.getLineList() != null)
        {
            saveLines(routing);
        }
        // ===== 与生产管控同步联动 =====
        if ("2".equals(routing.getRoutingStatus()))
        {
            // 停用：联动停用生产管控侧已同步路线（幂等）
            mmsRouteService.disableRoutingBySourceNo(exist.getRoutingNo());
        }
        else if ("1".equals(exist.getRoutingStatus()) && exist.getSyncRouteId() != null)
        {
            // 已发布路线内容变更：全量刷新生产管控侧（保持两边一致）
            syncToMms(routing.getRoutingId(), exist);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteRoutingByIds(Long[] routingIds)
    {
        for (Long routingId : routingIds)
        {
            PdmCraftRouting exist = routingMapper.selectRoutingById(routingId);
            if (exist != null && "1".equals(exist.getRoutingStatus()))
            {
                throw new ServiceException("工艺路线【" + exist.getRoutingNo() + "】已发布，不允许删除；请先停用");
            }
            // 已停用路线此前若同步过生产管控，删除时联动停用生产管控侧（保留追溯）
            if (exist != null && exist.getSyncRouteId() != null)
            {
                mmsRouteService.disableRoutingBySourceNo(exist.getRoutingNo());
            }
        }
        return routingMapper.deleteRoutingByIds(routingIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int publishRouting(Long routingId)
    {
        PdmCraftRouting exist = routingMapper.selectRoutingById(routingId);
        if (exist == null)
        {
            throw new ServiceException("工艺路线不存在或已删除");
        }
        if (!"0".equals(exist.getRoutingStatus()))
        {
            throw new ServiceException("仅「编制中」工艺路线允许发布");
        }
        List<PdmCraftRoutingLine> lines = routingMapper.selectLineByRoutingId(routingId);
        if (lines == null || lines.isEmpty())
        {
            throw new ServiceException("工艺路线【" + exist.getRoutingNo() + "】未维护工序明细，请先完善再发布");
        }
        PdmCraftRouting up = new PdmCraftRouting();
        up.setRoutingId(routingId);
        up.setRoutingStatus("1");
        up.setUpdateBy(SecurityUtils.getUsername());
        int rows = routingMapper.updateRouting(up);
        // 发布即同步生产管控（幂等 upsert；同步失败整体回滚，保证两边数据一致）
        Long mmsRouteId = syncToMms(routingId, exist);
        PdmCraftRouting syncMark = new PdmCraftRouting();
        syncMark.setRoutingId(routingId);
        syncMark.setSyncRouteId(mmsRouteId);
        routingMapper.updateRouting(syncMark);
        // 发布成功推送生产/计划相关岗位待办（协同办公消息中心）
        try
        {
            messageHelper.sendMessage("工艺路线发布：" + exist.getRoutingName(),
                    "工艺路线【" + exist.getRoutingNo() + " " + exist.getRoutingName() + "】已发布生效，"
                            + (exist.getProductName() != null ? "关联产品：" + exist.getProductName() + "，" : "")
                            + "共 " + lines.size() + " 道工序，已同步生产管控，可在工单执行时调取。",
                    "4", "2", "craft", routingId, "/craft/routing", null, null, "工艺路线");
        }
        catch (Exception ignore)
        {
            // 消息推送失败不阻断业务
        }
        return rows;
    }

    /**
     * 发布时同步工艺路线到生产管控（mms_route）
     * 沿用 pdm 路线编号（GX...）作为来源标识(source_no)，幂等：重复发布全量刷新
     */
    private Long syncToMms(Long routingId, PdmCraftRouting exist)
    {
        PdmCraftRouting full = routingMapper.selectRoutingById(routingId);
        List<PdmCraftRoutingLine> lines = full.getLineList() != null && !full.getLineList().isEmpty()
                ? full.getLineList() : routingMapper.selectLineByRoutingId(routingId);
        MmsRoute mmsRoute = new MmsRoute();
        mmsRoute.setSourceNo(exist.getRoutingNo());
        mmsRoute.setRouteName(exist.getRoutingName());
        mmsRoute.setProductId(resolveMmsProductId(exist.getProductId()));
        mmsRoute.setProductCode(exist.getProductCode());
        mmsRoute.setProductName(exist.getProductName());
        mmsRoute.setVersion(exist.getVersionNo());
        mmsRoute.setRemark("工艺设计下发：" + exist.getRoutingNo() + "（工艺设计/工艺路线同步）");
        List<MmsRouteProcess> processList = new ArrayList<>();
        if (lines != null)
        {
            for (PdmCraftRoutingLine line : lines)
            {
                MmsRouteProcess rp = new MmsRouteProcess();
                rp.setProcessName(line.getProcessName());
                rp.setStepSeq(line.getOpSeq());
                rp.setStdTime(line.getStandardHours());
                rp.setPrepTime(line.getPrepareHours());
                rp.setRemark(line.getOperationDesc());
                processList.add(rp);
            }
        }
        mmsRoute.setProcessList(processList);
        return mmsRouteService.receiveRouting(mmsRoute);
    }

    /**
     * pdm 产品档案 → 物料库产品ID映射：优先 material_id，缺失时按产品编码匹配物料库
     */
    private Long resolveMmsProductId(Long pdmProductId)
    {
        if (pdmProductId == null)
        {
            throw new ServiceException("工艺路线未关联产品档案，无法同步生产管控");
        }
        PdmProduct product = productMapper.selectProductById(pdmProductId);
        if (product == null)
        {
            throw new ServiceException("产品档案不存在，无法同步生产管控");
        }
        if (product.getMaterialId() != null)
        {
            return product.getMaterialId();
        }
        Long materialId = productMapper.selectMaterialIdByCode(product.getProductCode());
        if (materialId == null)
        {
            throw new ServiceException("产品[" + product.getProductCode() + "]未关联物料库物料，请先在物料库建立该成品/半成品后再发布");
        }
        return materialId;
    }

    /** 保存工序明细（全量替换，工序顺序自动按行号补齐） */
    private void saveLines(PdmCraftRouting routing)
    {
        routingMapper.deleteLineByRoutingId(routing.getRoutingId());
        List<PdmCraftRoutingLine> lines = routing.getLineList();
        if (lines != null && !lines.isEmpty())
        {
            int seq = 10;
            for (PdmCraftRoutingLine line : lines)
            {
                if (StringUtils.isEmpty(line.getProcessName()))
                {
                    throw new ServiceException("工序明细存在未填写工序名称的行");
                }
                if (line.getOpSeq() == null)
                {
                    line.setOpSeq(seq);
                }
                seq += 10;
                line.setRoutingId(routing.getRoutingId());
            }
            routingMapper.batchInsertLine(lines);
        }
    }

    // ===== 参数模板 =====

    @Override
    @DataScope(deptAlias = "pdm_craft_param_template")
    public List<PdmCraftParamTemplate> selectTemplateList(PdmCraftParamTemplate template)
    {
        return routingMapper.selectTemplateList(template);
    }

    @Override
    public PdmCraftParamTemplate selectTemplateById(Long templateId)
    {
        return routingMapper.selectTemplateById(templateId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertTemplate(PdmCraftParamTemplate template)
    {
        if (StringUtils.isEmpty(template.getTemplateName()) || StringUtils.isEmpty(template.getProcessName())
                || StringUtils.isEmpty(template.getParamKey()))
        {
            throw new ServiceException("模板名称、工序名称、参数名称不能为空");
        }
        template.setTemplateNo(mkNumberRuleService.generateNumber("pdm_ptpl"));
        template.setCreateBy(SecurityUtils.getUsername());
        template.setCreateTime(DateUtils.getNowDate());
        return routingMapper.insertTemplate(template);
    }

    @Override
    public int updateTemplate(PdmCraftParamTemplate template)
    {
        PdmCraftParamTemplate exist = routingMapper.selectTemplateById(template.getTemplateId());
        if (exist == null)
        {
            throw new ServiceException("参数模板不存在或已删除");
        }
        template.setTemplateNo(null);
        template.setUpdateBy(SecurityUtils.getUsername());
        return routingMapper.updateTemplate(template);
    }

    @Override
    public int deleteTemplateByIds(Long[] templateIds)
    {
        return routingMapper.deleteTemplateByIds(templateIds);
    }

    // ===== 知识库 =====

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Long copyCraftAsDraft(Long sourceCraftId, String newCraftName, String operator)
    {
        PdmCraft source = craftMapper.selectCraftById(sourceCraftId);
        if (source == null)
        {
            throw new ServiceException("源工艺档案不存在或已删除");
        }
        // 明细随主查询一并带出（selectCraftById 主表不含明细）
        source.setParamList(craftMapper.selectParamByCraftId(sourceCraftId));
        source.setSpecList(craftMapper.selectSpecByCraftId(sourceCraftId));
        // 组装新草稿：同产品，编制中状态，版本从 V1.0 重新开始
        PdmCraft draft = new PdmCraft();
        draft.setCraftNo(mkNumberRuleService.generateNumber("pdm_craft"));
        draft.setCraftName(StringUtils.isNotEmpty(newCraftName) ? newCraftName : source.getCraftName() + "-副本");
        draft.setCraftType(source.getCraftType());
        draft.setProductId(source.getProductId());
        draft.setProductCode(source.getProductCode());
        draft.setProductName(source.getProductName());
        draft.setFileUrl(source.getFileUrl());
        draft.setRemark("复制自工艺档案 " + source.getCraftNo() + "（V" + source.getVersionNo() + "）");
        draft.setCraftStatus("0");
        draft.setCreateBy(operator);
        draft.setCreateTime(DateUtils.getNowDate());
        craftMapper.insertCraft(draft);
        // 复制参数与规范明细（明细行携带新档案ID）
        if (source.getParamList() != null && !source.getParamList().isEmpty())
        {
            craftMapper.deleteParamByCraftId(draft.getCraftId());
            for (com.ruoyi.pdm.domain.PdmCraftParam p : source.getParamList())
            {
                p.setCraftId(draft.getCraftId());
            }
            craftMapper.batchInsertParam(source.getParamList());
        }
        if (source.getSpecList() != null && !source.getSpecList().isEmpty())
        {
            craftMapper.deleteSpecByCraftId(draft.getCraftId());
            for (com.ruoyi.pdm.domain.PdmCraftSpec s : source.getSpecList())
            {
                s.setCraftId(draft.getCraftId());
            }
            craftMapper.batchInsertSpec(source.getSpecList());
        }
        return draft.getCraftId();
    }

    @Override
    public Map<String, Object> compareCraft(Long craftIdA, Long craftIdB)
    {
        PdmCraft a = craftMapper.selectCraftById(craftIdA);
        PdmCraft b = craftMapper.selectCraftById(craftIdB);
        if (a == null || b == null)
        {
            throw new ServiceException("对比的工艺档案不存在或已删除");
        }
        Map<String, Object> result = new HashMap<>();
        // 明细随主查询一并带出（selectCraftById 主表不含明细）
        a.setParamList(craftMapper.selectParamByCraftId(craftIdA));
        b.setParamList(craftMapper.selectParamByCraftId(craftIdB));
        result.put("craftA", a);
        result.put("craftB", b);
        // 参数差异：按 工序+参数名 对齐
        List<Map<String, Object>> paramDiff = new ArrayList<>();
        List<com.ruoyi.pdm.domain.PdmCraftParam> pa = a.getParamList() == null ? new ArrayList<>() : a.getParamList();
        List<com.ruoyi.pdm.domain.PdmCraftParam> pb = b.getParamList() == null ? new ArrayList<>() : b.getParamList();
        for (com.ruoyi.pdm.domain.PdmCraftParam paramA : pa)
        {
            Map<String, Object> row = new HashMap<>();
            row.put("processName", paramA.getProcessName());
            row.put("paramKey", paramA.getParamKey());
            row.put("valueA", paramA.getParamValue());
            row.put("unitA", paramA.getUnit());
            row.put("toleranceA", paramA.getTolerance());
            com.ruoyi.pdm.domain.PdmCraftParam match = findParam(pb, paramA.getProcessName(), paramA.getParamKey());
            row.put("valueB", match == null ? null : match.getParamValue());
            row.put("unitB", match == null ? null : match.getUnit());
            row.put("toleranceB", match == null ? null : match.getTolerance());
            row.put("diff", match == null || !StringUtils.equals(paramA.getParamValue(), match.getParamValue()));
            paramDiff.add(row);
        }
        for (com.ruoyi.pdm.domain.PdmCraftParam paramB : pb)
        {
            if (findParam(pa, paramB.getProcessName(), paramB.getParamKey()) == null)
            {
                Map<String, Object> row = new HashMap<>();
                row.put("processName", paramB.getProcessName());
                row.put("paramKey", paramB.getParamKey());
                row.put("valueA", null);
                row.put("unitA", null);
                row.put("toleranceA", null);
                row.put("valueB", paramB.getParamValue());
                row.put("unitB", paramB.getUnit());
                row.put("toleranceB", paramB.getTolerance());
                row.put("diff", true);
                paramDiff.add(row);
            }
        }
        result.put("paramDiff", paramDiff);
        return result;
    }

    private com.ruoyi.pdm.domain.PdmCraftParam findParam(List<com.ruoyi.pdm.domain.PdmCraftParam> list,
            String processName, String paramKey)
    {
        for (com.ruoyi.pdm.domain.PdmCraftParam p : list)
        {
            if (StringUtils.equals(p.getProcessName(), processName) && StringUtils.equals(p.getParamKey(), paramKey))
            {
                return p;
            }
        }
        return null;
    }
}
