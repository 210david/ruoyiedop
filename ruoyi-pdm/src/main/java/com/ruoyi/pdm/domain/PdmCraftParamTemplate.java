package com.ruoyi.pdm.domain;

import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 工艺参数模板对象 pdm_craft_param_template
 *
 * 按产品线自定义参数模板，编制工艺档案加工参数时引用带入。
 * 方案依据：《研发管理（工艺设计）模块开发功能方案》表0 加工参数。
 *
 * @author ruoyi
 */
public class PdmCraftParamTemplate extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 模板ID */
    private Long templateId;

    /** 模板编号 */
    @Excel(name = "模板编号")
    private String templateNo;

    /** 模板名称 */
    @Excel(name = "模板名称")
    private String templateName;

    /** 适用产品线 */
    @Excel(name = "适用产品线")
    private String productLine;

    /** 工序名称 */
    @Excel(name = "工序名称")
    private String processName;

    /** 参数名称 */
    @Excel(name = "参数名称")
    private String paramKey;

    /** 默认参数值 */
    @Excel(name = "默认参数值")
    private String paramValue;

    /** 参数单位 */
    @Excel(name = "参数单位")
    private String unit;

    /** 允差范围 */
    @Excel(name = "允差范围")
    private String tolerance;

    /** 是否必填（0=否,1=是） */
    @Excel(name = "是否必填", readConverterExp = "0=否,1=是")
    private String isRequired;

    /** 排序号 */
    private Integer sortNum;

    /** 部门ID（数据权限） */
    private Long deptId;

    /** 删除标志（0存在 2删除） */
    private String delFlag;

    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }

    public Long getTemplateId() { return templateId; }
    public void setTemplateId(Long templateId) { this.templateId = templateId; }
    public String getTemplateNo() { return templateNo; }
    public void setTemplateNo(String templateNo) { this.templateNo = templateNo; }
    public String getTemplateName() { return templateName; }
    public void setTemplateName(String templateName) { this.templateName = templateName; }
    public String getProductLine() { return productLine; }
    public void setProductLine(String productLine) { this.productLine = productLine; }
    public String getProcessName() { return processName; }
    public void setProcessName(String processName) { this.processName = processName; }
    public String getParamKey() { return paramKey; }
    public void setParamKey(String paramKey) { this.paramKey = paramKey; }
    public String getParamValue() { return paramValue; }
    public void setParamValue(String paramValue) { this.paramValue = paramValue; }
    public String getUnit() { return unit; }
    public void setUnit(String unit) { this.unit = unit; }
    public String getTolerance() { return tolerance; }
    public void setTolerance(String tolerance) { this.tolerance = tolerance; }
    public String getIsRequired() { return isRequired; }
    public void setIsRequired(String isRequired) { this.isRequired = isRequired; }
    public Integer getSortNum() { return sortNum; }
    public void setSortNum(Integer sortNum) { this.sortNum = sortNum; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
}
