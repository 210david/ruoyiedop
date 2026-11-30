package com.ruoyi.mk.domain;

import java.math.BigDecimal;
import java.util.Date;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 客户 mk_customer（多类型客户体系：企业客户/经销商/个人客户）
 *
 * @author ruoyi
 */
public class MkCustomer extends BaseEntity
{
    /** 客户类型：直营客户 */
    public static final String TYPE_ENTERPRISE = "1";
    /** 客户类型：经销商 */
    public static final String TYPE_DEALER = "2";
    /** 客户类型：个人客户 */
    public static final String TYPE_PERSONAL = "3";
    /** 客户类型：代理商 */
    public static final String TYPE_AGENT = "4";
    /** 客户类型：其他 */
    public static final String TYPE_OTHER = "5";

    private static final long serialVersionUID = 1L;

    /** 客户ID */
    private Long customerId;

    /** 客户编号 */
    @Excel(name = "客户编号")
    private String customerNo;

    /** 客户名称 */
    @Excel(name = "客户名称")
    private String customerName;

    /** 客户类型（1直营客户 2经销商 3个人客户 4代理商 5其他） */
    @Excel(name = "客户类型", dictType = "mk_customer_type")
    private String customerType;

    /** 客户分类ID（mk_customer_category） */
    private Long categoryId;

    /** 客户分类名称（联查展示用） */
    private String categoryName;

    /** 上级经销商ID（仅经销商使用） */
    private Long parentCustomerId;

    /** 上级经销商名称（非数据库字段，用于列表展示） */
    private String parentCustomerName;

    /** 个人客户手机号（明文存储，接口层统一脱敏） */
    @Excel(name = "手机号")
    private String contactPhone;

    /** 统一社会信用代码 */
    @Excel(name = "统一社会信用代码")
    private String creditCode;

    /** 客户等级 */
    @Excel(name = "客户等级", dictType = "marketing_customer_level")
    private String customerLevel;

    /** 客户来源 */
    private String customerSource;

    /** 所属行业 */
    private String industry;

    /** 企业规模 */
    private String companySize;

    /** 省 */
    private String province;

    /** 市 */
    private String city;

    /** 区 */
    private String district;

    /** 详细地址 */
    private String address;

    /** 官网 */
    private String website;

    /** 客户状态 */
    @Excel(name = "客户状态", dictType = "marketing_customer_status")
    private String customerStatus;

    /** 首次接触时间 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "首次接触时间", width = 30, dateFormat = "yyyy-MM-dd")
    private Date firstContactDate;

    /** 合作开始时间 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "合作开始时间", width = 30, dateFormat = "yyyy-MM-dd")
    private Date cooperationDate;

    /** 累计交易额 */
    @Excel(name = "累计交易额")
    private BigDecimal totalAmount;

    /** 信用额度上限（0=不启用信用控制） */
    @Excel(name = "信用额度")
    private BigDecimal creditLimit;

    /** 账期天数 */
    @Excel(name = "账期天数")
    private Integer creditDays;

    /** 信用状态（0正常 1冻结） */
    @Excel(name = "信用状态", dictType = "mk_credit_status")
    private String creditStatus;

    /** 负责人ID */
    private Long userId;

    /** 负责人名称 */
    @Excel(name = "负责人")
    private String userName;

    /** 部门ID */
    private Long deptId;

    /** 部门名称 */
    @Excel(name = "部门")
    private String deptName;

    /** 标签ID数组（非数据库字段，用于表单提交） */
    private Long[] tagIds;

    /** 标签名称（非数据库字段，用于列表展示） */
    private String tagNames;

    /** 删除标志 */
    private String delFlag;

    /** 变更原因（非数据库字段，类型变更专用） */
    private String changeReason;

    /** 下级经销商（非数据库字段，层级树用） */
    private java.util.List<MkCustomer> children;

    public Long getCustomerId() { return customerId; }
    public void setCustomerId(Long customerId) { this.customerId = customerId; }
    public String getCustomerNo() { return customerNo; }
    public void setCustomerNo(String customerNo) { this.customerNo = customerNo; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public String getCustomerType() { return customerType; }
    public void setCustomerType(String customerType) { this.customerType = customerType; }

    /** 客户分类ID（mk_customer_category） */
    public Long getCategoryId() { return categoryId; }
    public void setCategoryId(Long categoryId) { this.categoryId = categoryId; }

    /** 客户分类名称（联查展示用） */
    public String getCategoryName() { return categoryName; }
    public void setCategoryName(String categoryName) { this.categoryName = categoryName; }
    public Long getParentCustomerId() { return parentCustomerId; }
    public void setParentCustomerId(Long parentCustomerId) { this.parentCustomerId = parentCustomerId; }
    public String getParentCustomerName() { return parentCustomerName; }
    public void setParentCustomerName(String parentCustomerName) { this.parentCustomerName = parentCustomerName; }
    public String getContactPhone() { return contactPhone; }
    public void setContactPhone(String contactPhone) { this.contactPhone = contactPhone; }
    public String getCreditCode() { return creditCode; }
    public void setCreditCode(String creditCode) { this.creditCode = creditCode; }
    public String getCustomerLevel() { return customerLevel; }
    public void setCustomerLevel(String customerLevel) { this.customerLevel = customerLevel; }
    public String getCustomerSource() { return customerSource; }
    public void setCustomerSource(String customerSource) { this.customerSource = customerSource; }
    public String getIndustry() { return industry; }
    public void setIndustry(String industry) { this.industry = industry; }
    public String getCompanySize() { return companySize; }
    public void setCompanySize(String companySize) { this.companySize = companySize; }
    public String getProvince() { return province; }
    public void setProvince(String province) { this.province = province; }
    public String getCity() { return city; }
    public void setCity(String city) { this.city = city; }
    public String getDistrict() { return district; }
    public void setDistrict(String district) { this.district = district; }
    public String getAddress() { return address; }
    public void setAddress(String address) { this.address = address; }
    public String getWebsite() { return website; }
    public void setWebsite(String website) { this.website = website; }
    public String getCustomerStatus() { return customerStatus; }
    public void setCustomerStatus(String customerStatus) { this.customerStatus = customerStatus; }
    public Date getFirstContactDate() { return firstContactDate; }
    public void setFirstContactDate(Date firstContactDate) { this.firstContactDate = firstContactDate; }
    public Date getCooperationDate() { return cooperationDate; }
    public void setCooperationDate(Date cooperationDate) { this.cooperationDate = cooperationDate; }
    public BigDecimal getTotalAmount() { return totalAmount; }
    public void setTotalAmount(BigDecimal totalAmount) { this.totalAmount = totalAmount; }
    public BigDecimal getCreditLimit() { return creditLimit; }
    public void setCreditLimit(BigDecimal creditLimit) { this.creditLimit = creditLimit; }
    public Integer getCreditDays() { return creditDays; }
    public void setCreditDays(Integer creditDays) { this.creditDays = creditDays; }
    public String getCreditStatus() { return creditStatus; }
    public void setCreditStatus(String creditStatus) { this.creditStatus = creditStatus; }
    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }
    public String getUserName() { return userName; }
    public void setUserName(String userName) { this.userName = userName; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public String getDeptName() { return deptName; }
    public void setDeptName(String deptName) { this.deptName = deptName; }
    public Long[] getTagIds() { return tagIds; }
    public void setTagIds(Long[] tagIds) { this.tagIds = tagIds; }
    public String getTagNames() { return tagNames; }
    public void setTagNames(String tagNames) { this.tagNames = tagNames; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public String getChangeReason() { return changeReason; }
    public void setChangeReason(String changeReason) { this.changeReason = changeReason; }
    public java.util.List<MkCustomer> getChildren() { return children; }
    public void setChildren(java.util.List<MkCustomer> children) { this.children = children; }
}
