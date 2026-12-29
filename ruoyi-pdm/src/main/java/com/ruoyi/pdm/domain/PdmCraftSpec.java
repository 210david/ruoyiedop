package com.ruoyi.pdm.domain;

import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 工艺操作规范明细对象 pdm_craft_spec
 *
 * 结构化操作规范：按工序维护分步说明，线上直接可读。
 *
 * @author ruoyi
 */
public class PdmCraftSpec extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 规范ID */
    private Long specId;

    /** 工艺档案ID */
    private Long craftId;

    /** 工序名称 */
    private String processName;

    /** 操作规范内容（分步说明） */
    private String specContent;

    /** 排序号 */
    private Integer orderNum;

    public Long getSpecId() { return specId; }
    public void setSpecId(Long specId) { this.specId = specId; }
    public Long getCraftId() { return craftId; }
    public void setCraftId(Long craftId) { this.craftId = craftId; }
    public String getProcessName() { return processName; }
    public void setProcessName(String processName) { this.processName = processName; }
    public String getSpecContent() { return specContent; }
    public void setSpecContent(String specContent) { this.specContent = specContent; }
    public Integer getOrderNum() { return orderNum; }
    public void setOrderNum(Integer orderNum) { this.orderNum = orderNum; }
}
