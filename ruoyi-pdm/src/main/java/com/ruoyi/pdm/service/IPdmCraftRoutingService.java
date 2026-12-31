package com.ruoyi.pdm.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.pdm.domain.PdmCraftRouting;
import com.ruoyi.pdm.domain.PdmCraftParamTemplate;

/**
 * 工艺路线/参数模板/知识库 Service 接口
 *
 * @author ruoyi
 */
public interface IPdmCraftRoutingService
{
    // ===== 工艺路线 =====
    public List<PdmCraftRouting> selectRoutingList(PdmCraftRouting routing);

    public PdmCraftRouting selectRoutingById(Long routingId);

    public int insertRouting(PdmCraftRouting routing);

    public int updateRouting(PdmCraftRouting routing);

    public int deleteRoutingByIds(Long[] routingIds);

    /** 发布工艺路线（编制中→已发布） */
    public int publishRouting(Long routingId);

    // ===== 参数模板 =====
    public List<PdmCraftParamTemplate> selectTemplateList(PdmCraftParamTemplate template);

    public PdmCraftParamTemplate selectTemplateById(Long templateId);

    public int insertTemplate(PdmCraftParamTemplate template);

    public int updateTemplate(PdmCraftParamTemplate template);

    public int deleteTemplateByIds(Long[] templateIds);

    // ===== 知识库 =====

    /**
     * 复制历史工艺为新草稿（知识库沉淀）：
     * 复制工艺档案基本信息+参数明细+规范明细为新编制中档案（编号重新生成，版本从 V1.0 开始）。
     */
    public Long copyCraftAsDraft(Long sourceCraftId, String newCraftName, String operator);

    /**
     * 工艺方案对比：返回两个工艺档案的关键信息对照（基本信息+参数+规范）。
     */
    public Map<String, Object> compareCraft(Long craftIdA, Long craftIdB);
}
