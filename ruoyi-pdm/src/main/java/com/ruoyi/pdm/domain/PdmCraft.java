package com.ruoyi.pdm.domain;

import java.util.Date;
import java.util.List;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 工艺档案对象 pdm_craft
 *
 * 工艺设计（研发管理-工艺设计）模块主表：工艺方案/加工参数/操作规范的聚合入口，
 * 一档多版本，版本机制挂接 pdm_doc_version（biz_type=4）。
 *
 * @author ruoyi
 */
public class PdmCraft extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 工艺档案ID */
    private Long craftId;

    /** 工艺编号（pdm_craft 规则自动生成） */
    @Excel(name = "工艺编号")
    private String craftNo;

    /** 工艺名称 */
    @Excel(name = "工艺名称")
    private String craftName;

    /** 工艺类型（字典 pdm_craft_type） */
    @Excel(name = "工艺类型", dictType = "pdm_craft_type")
    private String craftType;

    /** 产品档案ID */
    private Long productId;

    /** 产品编码（冗余，工单按此引用生效工艺） */
    @Excel(name = "产品编码")
    private String productCode;

    /** 产品名称（冗余） */
    @Excel(name = "产品名称")
    private String productName;

    /** 当前生效版本号（发布时回填） */
    @Excel(name = "生效版本")
    private String versionNo;

    /** 工艺状态（字典 pdm_craft_status） */
    @Excel(name = "工艺状态", dictType = "pdm_craft_status")
    private String craftStatus;

    /** 工艺文件附件（Word/PDF，最新版本文件） */
    private String fileUrl;

    /** 发布时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    @Excel(name = "发布时间", width = 30, dateFormat = "yyyy-MM-dd HH:mm:ss")
    private Date publishTime;

    /** 发布人 */
    @Excel(name = "发布人")
    private String publishBy;

    /** 部门ID（数据权限） */
    private Long deptId;

    /** 删除标志 */
    private String delFlag;

    /** 加工参数明细（主子表） */
    private List<PdmCraftParam> paramList;

    /** 操作规范明细（主子表） */
    private List<PdmCraftSpec> specList;

    /** 发布说明（瞬态入参） */
    private String publishRemark;

    public Long getCraftId() { return craftId; }
    public void setCraftId(Long craftId) { this.craftId = craftId; }
    public String getCraftNo() { return craftNo; }
    public void setCraftNo(String craftNo) { this.craftNo = craftNo; }
    public String getCraftName() { return craftName; }
    public void setCraftName(String craftName) { this.craftName = craftName; }
    public String getCraftType() { return craftType; }
    public void setCraftType(String craftType) { this.craftType = craftType; }
    public Long getProductId() { return productId; }
    public void setProductId(Long productId) { this.productId = productId; }
    public String getProductCode() { return productCode; }
    public void setProductCode(String productCode) { this.productCode = productCode; }
    public String getProductName() { return productName; }
    public void setProductName(String productName) { this.productName = productName; }
    public String getVersionNo() { return versionNo; }
    public void setVersionNo(String versionNo) { this.versionNo = versionNo; }
    public String getCraftStatus() { return craftStatus; }
    public void setCraftStatus(String craftStatus) { this.craftStatus = craftStatus; }
    public String getFileUrl() { return fileUrl; }
    public void setFileUrl(String fileUrl) { this.fileUrl = fileUrl; }
    public Date getPublishTime() { return publishTime; }
    public void setPublishTime(Date publishTime) { this.publishTime = publishTime; }
    public String getPublishBy() { return publishBy; }
    public void setPublishBy(String publishBy) { this.publishBy = publishBy; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public List<PdmCraftParam> getParamList() { return paramList; }
    public void setParamList(List<PdmCraftParam> paramList) { this.paramList = paramList; }
    public List<PdmCraftSpec> getSpecList() { return specList; }
    public void setSpecList(List<PdmCraftSpec> specList) { this.specList = specList; }
    public String getPublishRemark() { return publishRemark; }
    public void setPublishRemark(String publishRemark) { this.publishRemark = publishRemark; }
}
