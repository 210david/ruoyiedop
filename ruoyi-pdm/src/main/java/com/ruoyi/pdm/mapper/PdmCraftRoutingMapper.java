package com.ruoyi.pdm.mapper;

import java.util.List;
import com.ruoyi.pdm.domain.PdmCraftRouting;
import com.ruoyi.pdm.domain.PdmCraftRoutingLine;
import com.ruoyi.pdm.domain.PdmCraftParamTemplate;

/**
 * 工艺路线/参数模板 Mapper 接口
 *
 * @author ruoyi
 */
public interface PdmCraftRoutingMapper
{
    /** 查询工艺路线列表 */
    public List<PdmCraftRouting> selectRoutingList(PdmCraftRouting routing);

    /** 查询工艺路线（含明细） */
    public PdmCraftRouting selectRoutingById(Long routingId);

    /** 新增工艺路线 */
    public int insertRouting(PdmCraftRouting routing);

    /** 修改工艺路线 */
    public int updateRouting(PdmCraftRouting routing);

    /** 删除工艺路线 */
    public int deleteRoutingByIds(Long[] routingIds);

    /** 查询工序明细 */
    public List<PdmCraftRoutingLine> selectLineByRoutingId(Long routingId);

    /** 批量插入工序明细 */
    public int batchInsertLine(List<PdmCraftRoutingLine> lineList);

    /** 删除工序明细 */
    public int deleteLineByRoutingId(Long routingId);

    /** 查询参数模板列表 */
    public List<PdmCraftParamTemplate> selectTemplateList(PdmCraftParamTemplate template);

    /** 查询参数模板 */
    public PdmCraftParamTemplate selectTemplateById(Long templateId);

    /** 新增参数模板 */
    public int insertTemplate(PdmCraftParamTemplate template);

    /** 修改参数模板 */
    public int updateTemplate(PdmCraftParamTemplate template);

    /** 删除参数模板 */
    public int deleteTemplateByIds(Long[] templateIds);
}
