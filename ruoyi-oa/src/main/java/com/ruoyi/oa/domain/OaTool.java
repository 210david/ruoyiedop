package com.ruoyi.oa.domain;

import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 常用工具对象 biz_oa_tool
 *
 * @author ruoyi
 */
public class OaTool extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long toolId;

    @Excel(name = "工具名称")
    private String toolName;

    /** 工具分类（1=内部系统,2=在线工具,3=下载资源,4=其他） */
    @Excel(name = "工具分类", readConverterExp = "1=内部系统,2=在线工具,3=下载资源,4=其他")
    private String category;

    @Excel(name = "工具地址")
    private String toolUrl;

    @Excel(name = "备注")
    private String remark;

    /** 排序号 */
    @Excel(name = "排序号")
    private Integer sortNo;

    /** 状态（0=启用,1=停用） */
    @Excel(name = "状态", readConverterExp = "0=启用,1=停用")
    private String status;

    private String delFlag;

    public Long getToolId() { return toolId; }
    public void setToolId(Long toolId) { this.toolId = toolId; }
    public String getToolName() { return toolName; }
    public void setToolName(String toolName) { this.toolName = toolName; }
    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }
    public String getToolUrl() { return toolUrl; }
    public void setToolUrl(String toolUrl) { this.toolUrl = toolUrl; }
    public Integer getSortNo() { return sortNo; }
    public void setSortNo(Integer sortNo) { this.sortNo = sortNo; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
