package com.ruoyi.oa.domain;

import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotBlank;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 文档管理对象 biz_oa_document
 */
public class OaDocument extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long docId;

    @Excel(name = "文档编号")
    private String docCode;

    @NotBlank(message = "文档名称不能为空")
    @Excel(name = "文档名称")
    private String docName;

    @Excel(name = "文档分类", dictType = "oa_doc_type")
    private String docType;

    @Excel(name = "密级", dictType = "oa_doc_level")
    private String docLevel;

    @Excel(name = "版本号")
    private String version;

    @Excel(name = "编制人")
    private String author;

    @Excel(name = "所属部门")
    private String deptName;

    @Excel(name = "关键词")
    private String keywords;

    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "发布日期", width = 120, dateFormat = "yyyy-MM-dd")
    private Date publishDate;

    @Excel(name = "状态", dictType = "oa_doc_status")
    private String status;

    private String attachment;

    private String delFlag;

    public Long getDocId() { return docId; }
    public void setDocId(Long docId) { this.docId = docId; }
    public String getDocCode() { return docCode; }
    public void setDocCode(String docCode) { this.docCode = docCode; }
    public String getDocName() { return docName; }
    public void setDocName(String docName) { this.docName = docName; }
    public String getDocType() { return docType; }
    public void setDocType(String docType) { this.docType = docType; }
    public String getDocLevel() { return docLevel; }
    public void setDocLevel(String docLevel) { this.docLevel = docLevel; }
    public String getVersion() { return version; }
    public void setVersion(String version) { this.version = version; }
    public String getAuthor() { return author; }
    public void setAuthor(String author) { this.author = author; }
    public String getDeptName() { return deptName; }
    public void setDeptName(String deptName) { this.deptName = deptName; }
    public String getKeywords() { return keywords; }
    public void setKeywords(String keywords) { this.keywords = keywords; }
    public Date getPublishDate() { return publishDate; }
    public void setPublishDate(Date publishDate) { this.publishDate = publishDate; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getAttachment() { return attachment; }
    public void setAttachment(String attachment) { this.attachment = attachment; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
