package com.ruoyi.oa.domain;

import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotBlank;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 图书台账对象 biz_oa_book
 */
public class OaBook extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long bookId;

    @Excel(name = "图书编号")
    private String bookCode;

    @NotBlank(message = "图书名称不能为空")
    @Excel(name = "图书名称")
    private String bookName;

    @Excel(name = "图书分类", dictType = "oa_book_type")
    private String bookType;

    @Excel(name = "作者")
    private String author;

    @Excel(name = "出版社")
    private String press;

    @Excel(name = "ISBN")
    private String isbn;

    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "出版日期", width = 120, dateFormat = "yyyy-MM-dd")
    private Date publishDate;

    @Excel(name = "馆藏册数")
    private Integer totalQty;

    @Excel(name = "可借册数")
    private Integer availableQty;

    @Excel(name = "存放位置")
    private String location;

    @Excel(name = "保管人")
    private String keeperName;

    @Excel(name = "状态", dictType = "oa_book_status")
    private String status;

    private String attachment;

    private String delFlag;

    public Long getBookId() { return bookId; }
    public void setBookId(Long bookId) { this.bookId = bookId; }
    public String getBookCode() { return bookCode; }
    public void setBookCode(String bookCode) { this.bookCode = bookCode; }
    public String getBookName() { return bookName; }
    public void setBookName(String bookName) { this.bookName = bookName; }
    public String getBookType() { return bookType; }
    public void setBookType(String bookType) { this.bookType = bookType; }
    public String getAuthor() { return author; }
    public void setAuthor(String author) { this.author = author; }
    public String getPress() { return press; }
    public void setPress(String press) { this.press = press; }
    public String getIsbn() { return isbn; }
    public void setIsbn(String isbn) { this.isbn = isbn; }
    public Date getPublishDate() { return publishDate; }
    public void setPublishDate(Date publishDate) { this.publishDate = publishDate; }
    public Integer getTotalQty() { return totalQty; }
    public void setTotalQty(Integer totalQty) { this.totalQty = totalQty; }
    public Integer getAvailableQty() { return availableQty; }
    public void setAvailableQty(Integer availableQty) { this.availableQty = availableQty; }
    public String getLocation() { return location; }
    public void setLocation(String location) { this.location = location; }
    public String getKeeperName() { return keeperName; }
    public void setKeeperName(String keeperName) { this.keeperName = keeperName; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getAttachment() { return attachment; }
    public void setAttachment(String attachment) { this.attachment = attachment; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
}
