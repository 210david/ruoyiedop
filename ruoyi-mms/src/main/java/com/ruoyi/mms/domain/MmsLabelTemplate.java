package com.ruoyi.mms.domain;

import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 标签模板表 mms_label_template
 *
 * @author ruoyi
 */
public class MmsLabelTemplate extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 模板id */
    private Long id;

    /** 模板编码 */
    @Excel(name = "模板编码")
    private String templateCode;

    /** 模板名称 */
    @Excel(name = "模板名称")
    private String templateName;

    /** 打印语言 TSPL/ZPL */
    @Excel(name = "打印语言")
    private String printerLang;

    /** 标签宽mm */
    @Excel(name = "宽度mm")
    private java.math.BigDecimal labelWidthMm;

    /** 标签高mm */
    @Excel(name = "高度mm")
    private java.math.BigDecimal labelHeightMm;

    /** 模板正文，变量用 ${field} */
    private String content;

    /** 版本 */
    @Excel(name = "版本")
    private Integer version;

    /** 状态 0正常 1停用 */
    @Excel(name = "状态", readConverterExp = "0=正常,1=停用")
    private String status;

    /** 删除标志 */
    private String delFlag;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getTemplateCode() { return templateCode; }
    public void setTemplateCode(String templateCode) { this.templateCode = templateCode; }
    public String getTemplateName() { return templateName; }
    public void setTemplateName(String templateName) { this.templateName = templateName; }
    public String getPrinterLang() { return printerLang; }
    public void setPrinterLang(String printerLang) { this.printerLang = printerLang; }
    public java.math.BigDecimal getLabelWidthMm() { return labelWidthMm; }
    public void setLabelWidthMm(java.math.BigDecimal labelWidthMm) { this.labelWidthMm = labelWidthMm; }
    public java.math.BigDecimal getLabelHeightMm() { return labelHeightMm; }
    public void setLabelHeightMm(java.math.BigDecimal labelHeightMm) { this.labelHeightMm = labelHeightMm; }
    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }
    public Integer getVersion() { return version; }
    public void setVersion(Integer version) { this.version = version; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
