package com.ruoyi.mk.service.impl;

import com.ruoyi.common.annotation.DataScope;
import java.util.Date;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.DictUtils;
import com.ruoyi.mk.domain.MkContact;
import com.ruoyi.mk.domain.MkCustomer;
import com.ruoyi.mk.domain.MkLead;
import com.ruoyi.mk.domain.MkLeadLog;
import com.ruoyi.mk.mapper.MkContactMapper;
import com.ruoyi.mk.mapper.MkCustomerMapper;
import com.ruoyi.mk.mapper.MkLeadLogMapper;
import com.ruoyi.mk.mapper.MkLeadMapper;
import com.ruoyi.mk.service.IMkLeadService;
import com.ruoyi.mk.service.IMkNumberRuleService;

/**
 * 线索 Service实现
 *
 * @author ruoyi
 */
@Service
public class MkLeadServiceImpl implements IMkLeadService
{
    @Autowired
    private MkLeadMapper mkLeadMapper;

    @Autowired
    private MkCustomerMapper mkCustomerMapper;

    @Autowired
    private MkContactMapper mkContactMapper;

    @Autowired
    private MkLeadLogMapper mkLeadLogMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private com.ruoyi.mk.service.IMkApprovalSwitchService mkApprovalSwitchService;

    /**
     * 记录线索操作日志
     */
    private void logLeadAction(Long leadId, String actionType, String actionDesc)
    {
        MkLeadLog log = new MkLeadLog();
        log.setLeadId(leadId);
        log.setActionType(actionType);
        log.setActionDesc(actionDesc);
        log.setOperatorId(SecurityUtils.getUserId());
        log.setOperatorName(SecurityUtils.getUsername());
        mkLeadLogMapper.insertLeadLog(log);
    }

    @Override
    @DataScope(deptAlias = "l", userAlias = "l")
    public List<MkLead> selectLeadList(MkLead lead)
    {
        return mkLeadMapper.selectLeadList(lead);
    }

    @Override
    public MkLead selectLeadById(Long leadId)
    {
        return mkLeadMapper.selectLeadById(leadId);
    }

    @Override
    public int insertLead(MkLead lead)
    {
        lead.setDelFlag("0");
        if (lead.getLeadStatus() == null)
        {
            lead.setLeadStatus("0");
        }
        if (lead.getLeadGrade() == null)
        {
            lead.setLeadGrade("D");
        }
        if (lead.getIsPublic() == null)
        {
            lead.setIsPublic("1");
        }
        if (lead.getLeadScore() == null)
        {
            lead.setLeadScore(0);
        }
        // 自动生成线索编号
        if (StringUtils.isEmpty(lead.getLeadNo()))
        {
            lead.setLeadNo(mkNumberRuleService.generateNumber("lead"));
        }
        // 自动评分
        autoScoreLead(lead);
        int rows = mkLeadMapper.insertLead(lead);
        if (rows > 0)
        {
            logLeadAction(lead.getLeadId(), "create", "创建线索：" + (lead.getCompanyName() != null ? lead.getCompanyName() : ""));
        }
        return rows;
    }

    @Override
    public int updateLead(MkLead lead)
    {
        int rows = mkLeadMapper.updateLead(lead);
        if (rows > 0)
        {
            logLeadAction(lead.getLeadId(), "status_change", "更新线索信息");
        }
        return rows;
    }

    @Override
    public int deleteLeadByIds(Long[] leadIds)
    {
        return mkLeadMapper.deleteLeadByIds(leadIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int receiveLead(MkLead lead)
    {
        MkLead dbLead = mkLeadMapper.selectLeadById(lead.getLeadId());
        if (dbLead == null)
        {
            throw new ServiceException("线索不存在");
        }
        if (!"1".equals(dbLead.getIsPublic()))
        {
            throw new ServiceException("非公海线索，无法领取");
        }
        if ("1".equals(dbLead.getReceiveStatus()))
        {
            throw new ServiceException("该线索已有领取申请待审批");
        }
        lead.setReceiveStatus("1");
        lead.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkLeadMapper.receiveLead(lead);
        if (rows > 0)
        {
            String desc = "申请领取线索";
            if (lead.getReceiveApplyUserName() != null)
            {
                desc += "，申请人：" + lead.getReceiveApplyUserName();
            }
            logLeadAction(lead.getLeadId(), "apply", desc);
        }
        // 审批开关关闭时：直接复用审批逻辑自动通过（线索移出公海，分配给申请人）
        if (rows > 0 && !mkApprovalSwitchService.isEnabled("mk_lead_pool_claim"))
        {
            lead.setReceiveRemark(com.ruoyi.mk.service.IMkApprovalSwitchService.AUTO_AUDIT_OPINION);
            approveReceive(lead);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int approveReceive(MkLead lead)
    {
        MkLead dbLead = mkLeadMapper.selectLeadById(lead.getLeadId());
        if (dbLead == null)
        {
            throw new ServiceException("线索不存在");
        }
        if (!"1".equals(dbLead.getReceiveStatus()))
        {
            throw new ServiceException("该线索无待审批的领取申请");
        }
        lead.setReceiveApproveUserId(SecurityUtils.getUserId());
        lead.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkLeadMapper.approveReceive(lead);
        if (rows > 0)
        {
            String desc = "审批通过，分配给申请人";
            if (lead.getReceiveRemark() != null && !lead.getReceiveRemark().isEmpty())
            {
                desc += "，审批意见：" + lead.getReceiveRemark();
            }
            logLeadAction(lead.getLeadId(), "approve", desc);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int rejectReceive(MkLead lead)
    {
        MkLead dbLead = mkLeadMapper.selectLeadById(lead.getLeadId());
        if (dbLead == null)
        {
            throw new ServiceException("线索不存在");
        }
        if (!"1".equals(dbLead.getReceiveStatus()))
        {
            throw new ServiceException("该线索无待审批的领取申请");
        }
        lead.setReceiveApproveUserId(SecurityUtils.getUserId());
        lead.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkLeadMapper.rejectReceive(lead);
        if (rows > 0)
        {
            String desc = "审批退回";
            if (lead.getReceiveRemark() != null && !lead.getReceiveRemark().isEmpty())
            {
                desc += "，退回原因：" + lead.getReceiveRemark();
            }
            logLeadAction(lead.getLeadId(), "reject", desc);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int assignLead(MkLead lead)
    {
        MkLead dbLead = mkLeadMapper.selectLeadById(lead.getLeadId());
        if (dbLead == null)
        {
            throw new ServiceException("线索不存在");
        }
        if ("4".equals(dbLead.getLeadStatus()))
        {
            throw new ServiceException("已转化的线索不能分配");
        }
        if ("5".equals(dbLead.getLeadStatus()))
        {
            throw new ServiceException("无效线索不能分配");
        }
        lead.setIsPublic("0");
        lead.setReceiveTime(new Date());
        lead.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkLeadMapper.assignLead(lead);
        if (rows > 0)
        {
            String desc = "分配线索";
            if (lead.getUserName() != null)
            {
                desc += "，负责人：" + lead.getUserName();
            }
            logLeadAction(lead.getLeadId(), "assign", desc);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int convertLead(MkLead lead)
    {
        MkLead dbLead = mkLeadMapper.selectLeadById(lead.getLeadId());
        if (dbLead == null)
        {
            throw new ServiceException("线索不存在");
        }
        if ("4".equals(dbLead.getLeadStatus()))
        {
            throw new ServiceException("线索已转化，请勿重复操作");
        }
        // 创建客户
        if (lead.getConvertCustomerId() == null)
        {
            MkCustomer customer = new MkCustomer();
            customer.setCustomerName(dbLead.getCompanyName());
            customer.setCustomerNo(mkNumberRuleService.generateNumber("customer"));
            customer.setIndustry(dbLead.getIndustry());
            customer.setCompanySize(dbLead.getCompanySize());
            customer.setAddress(dbLead.getAddress());
            customer.setCustomerLevel("4");
            customer.setCustomerSource(dbLead.getLeadSource());
            customer.setCustomerStatus("0");
            customer.setFirstContactDate(new Date());
            // 如果线索有负责人则继承，否则将当前操作人设为负责人（确保客户在正常列表可见）
            if (dbLead.getUserId() != null)
            {
                customer.setUserId(dbLead.getUserId());
                customer.setDeptId(dbLead.getDeptId());
            }
            else
            {
                customer.setUserId(SecurityUtils.getUserId());
                customer.setDeptId(SecurityUtils.getLoginUser().getDeptId());
            }
            customer.setDelFlag("0");
            customer.setCreateBy(SecurityUtils.getUsername());
            mkCustomerMapper.insertCustomer(customer);
            lead.setConvertCustomerId(customer.getCustomerId());

            // 自动创建联系人（从线索的联系人信息）
            if (StringUtils.isNotEmpty(dbLead.getContactName()))
            {
                MkContact contact = new MkContact();
                contact.setCustomerId(customer.getCustomerId());
                contact.setCustomerName(customer.getCustomerName());
                contact.setName(dbLead.getContactName());
                contact.setPhone(dbLead.getContactPhone());
                contact.setEmail(dbLead.getContactEmail());
                contact.setPosition(dbLead.getPosition());
                contact.setIsKey("1");
                contact.setIsPrimary("1");
                contact.setDelFlag("0");
                contact.setCreateBy(SecurityUtils.getUsername());
                mkContactMapper.insertContact(contact);
            }
        }
        lead.setLeadStatus("4");
        lead.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkLeadMapper.convertLead(lead);
        if (rows > 0)
        {
            logLeadAction(lead.getLeadId(), "convert", "线索转化为客户，客户ID：" + lead.getConvertCustomerId());
        }
        return rows;
    }

    // ====== P1: 批量操作 + 退回公海 ======

    @Override
    @Transactional(rollbackFor = Exception.class)
public int batchAssign(Long[] leadIds, Long userId, Long deptId, String userName, String deptName)
{
int rows = mkLeadMapper.batchAssignLeads(leadIds, userId, deptId, userName, deptName, SecurityUtils.getUsername());
if (rows > 0)
{
String desc = "批量分配线索";
if (userName != null)
{
desc += "，负责人：" + userName;
}
for (Long leadId : leadIds)
{
logLeadAction(leadId, "assign", desc);
}
}
return rows;
}

    @Override
    @Transactional(rollbackFor = Exception.class)
public int batchUpdateStatus(Long[] leadIds, String leadStatus)
{
int rows = mkLeadMapper.batchUpdateStatus(leadIds, leadStatus, SecurityUtils.getUsername());
if (rows > 0)
{
for (Long leadId : leadIds)
{
logLeadAction(leadId, "status_change", "批量变更状态为：" + leadStatus);
}
}
return rows;
}

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int releaseToPool(Long leadId)
    {
        MkLead dbLead = mkLeadMapper.selectLeadById(leadId);
        if (dbLead == null)
        {
            throw new ServiceException("线索不存在");
        }
        if ("4".equals(dbLead.getLeadStatus()))
        {
            throw new ServiceException("已转化的线索不能退回公海");
        }
        if ("5".equals(dbLead.getLeadStatus()))
        {
            throw new ServiceException("无效线索不能退回公海");
        }
        if ("1".equals(dbLead.getIsPublic()))
        {
            throw new ServiceException("线索已在公海，无需重复操作");
        }
        int rows = mkLeadMapper.releaseToPool(leadId, SecurityUtils.getUsername());
        if (rows > 0)
        {
            logLeadAction(leadId, "release", "退回公海");
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public AjaxResult importLead(List<MkLead> leadList, Boolean isUpdateSupport, String operName)
    {
        if (StringUtils.isNull(leadList) || leadList.size() == 0)
        {
            return AjaxResult.error("导入线索数据不能为空！");
        }
        int successNum = 0;
        int failureNum = 0;
        List<Map<String, Object>> successList = new ArrayList<>();
        List<Map<String, Object>> failureList = new ArrayList<>();
        for (MkLead row : leadList)
        {
            try
            {
                if (StringUtils.isEmpty(row.getCompanyName()))
                {
                    throw new RuntimeException("企业名称不能为空");
                }
                // 字典类字段合法性校验
                validateDictFields(row);
                // 检查是否已存在（按企业名称匹配）
                MkLead query = new MkLead();
                query.setCompanyName(row.getCompanyName());
                List<MkLead> existing = mkLeadMapper.selectLeadList(query);
                if (existing.size() > 0)
                {
                    if (isUpdateSupport)
                    {
                        MkLead existingLead = existing.get(0);
                        row.setLeadId(existingLead.getLeadId());
                        row.setUpdateBy(operName);
                        mkLeadMapper.updateLead(row);
                        logLeadAction(row.getLeadId(), "status_change", "导入更新线索");
                        successNum++;
                        successList.add(buildSuccessItem(row, "更新成功"));
                    }
                    else
                    {
                        failureNum++;
                        failureList.add(buildFailureItem(row, "线索已存在，未勾选更新选项"));
                    }
                }
                else
                {
                    row.setDelFlag("0");
                    if (row.getLeadStatus() == null)
                    {
                        row.setLeadStatus("0");
                    }
                    if (row.getLeadGrade() == null)
                    {
                        row.setLeadGrade("D");
                    }
                    if (row.getIsPublic() == null)
                    {
                        row.setIsPublic("1");
                    }
                    if (row.getLeadScore() == null)
                    {
                        row.setLeadScore(0);
                    }
                    if (StringUtils.isEmpty(row.getLeadNo()))
                    {
                        row.setLeadNo(mkNumberRuleService.generateNumber("lead"));
                    }
                    autoScoreLead(row);
                    row.setCreateBy(operName);
                    mkLeadMapper.insertLead(row);
                    logLeadAction(row.getLeadId(), "create", "导入创建线索：" + row.getCompanyName());
                    successNum++;
                    successList.add(buildSuccessItem(row, "导入成功"));
                }
            }
            catch (Exception e)
            {
                failureNum++;
                String errMsg = e.getMessage();
                if (errMsg != null && errMsg.length() > 200) { errMsg = errMsg.substring(0, 200) + "..."; }
                failureList.add(buildFailureItem(row, errMsg != null ? errMsg : "未知错误"));
            }
        }
        // 构建返回结果（结构化明细）
        AjaxResult ajax = AjaxResult.success();
        ajax.put("successNum", successNum);
        ajax.put("failureNum", failureNum);
        ajax.put("successList", successList);
        ajax.put("failureList", failureList);
        if (failureNum > 0 && successNum == 0)
        {
            ajax.put("code", 500);
            ajax.put("msg", "导入失败，共 " + failureNum + " 条数据异常");
        }
        else if (failureNum > 0)
        {
            ajax.put("msg", "部分导入成功：成功 " + successNum + " 条，失败 " + failureNum + " 条");
        }
        else
        {
            ajax.put("msg", "导入成功，共 " + successNum + " 条");
        }
        return ajax;
    }

    /**
     * 校验字典类字段：所属行业、企业规模、线索来源、等级、状态
     */
    private void validateDictFields(MkLead row)
    {
        validateDictTypeField("所属行业", row.getIndustry(), "marketing_industry");
        validateDictTypeField("企业规模", row.getCompanySize(), "marketing_company_size");
        validateDictTypeField("线索来源", row.getLeadSource(), "marketing_customer_source");
        validateDictTypeField("等级", row.getLeadGrade(), "marketing_lead_grade");
        validateDictTypeField("状态", row.getLeadStatus(), "marketing_lead_status");
        // 评分校验
        if (row.getLeadScore() != null && (row.getLeadScore() < 0 || row.getLeadScore() > 100))
        {
            throw new RuntimeException("评分必须为0-100之间的整数");
        }
    }

    private void validateDictTypeField(String fieldLabel, String value, String dictType)
    {
        if (StringUtils.isNotEmpty(value))
        {
            String label = DictUtils.getDictLabel(dictType, value);
            if (StringUtils.isEmpty(label))
            {
                throw new RuntimeException(fieldLabel + "值不合法，请填写文字描述");
            }
        }
    }

    /**
     * 构建成功明细项
     */
    private Map<String, Object> buildSuccessItem(MkLead row, String result)
    {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("leadNo", row.getLeadNo() != null ? row.getLeadNo() : "");
        item.put("companyName", row.getCompanyName() != null ? row.getCompanyName() : "");
        item.put("contactName", row.getContactName() != null ? row.getContactName() : "");
        item.put("contactPhone", row.getContactPhone() != null ? row.getContactPhone() : "");
        item.put("contactEmail", row.getContactEmail() != null ? row.getContactEmail() : "");
        item.put("position", row.getPosition() != null ? row.getPosition() : "");
        item.put("industry", dictText(row.getIndustry(), "marketing_industry"));
        item.put("companySize", dictText(row.getCompanySize(), "marketing_company_size"));
        item.put("address", row.getAddress() != null ? row.getAddress() : "");
        item.put("leadSource", dictText(row.getLeadSource(), "marketing_customer_source"));
        item.put("requirementDesc", row.getRequirementDesc() != null ? row.getRequirementDesc() : "");
        item.put("leadScore", row.getLeadScore() != null ? row.getLeadScore().toString() : "");
        item.put("leadGrade", dictText(row.getLeadGrade(), "marketing_lead_grade"));
        item.put("leadStatus", dictText(row.getLeadStatus(), "marketing_lead_status"));
        item.put("userName", row.getUserName() != null ? row.getUserName() : "");
        item.put("result", result);
        return item;
    }

    /**
     * 构建失败明细项（去掉自动生成的线索编号，列与导入模板对齐）
     */
    private Map<String, Object> buildFailureItem(MkLead row, String errorReason)
    {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("companyName", row.getCompanyName() != null ? row.getCompanyName() : "");
        item.put("contactName", row.getContactName() != null ? row.getContactName() : "");
        item.put("contactPhone", row.getContactPhone() != null ? row.getContactPhone() : "");
        item.put("contactEmail", row.getContactEmail() != null ? row.getContactEmail() : "");
        item.put("position", row.getPosition() != null ? row.getPosition() : "");
        item.put("industry", dictText(row.getIndustry(), "marketing_industry"));
        item.put("companySize", dictText(row.getCompanySize(), "marketing_company_size"));
        item.put("address", row.getAddress() != null ? row.getAddress() : "");
        item.put("leadSource", dictText(row.getLeadSource(), "marketing_customer_source"));
        item.put("requirementDesc", row.getRequirementDesc() != null ? row.getRequirementDesc() : "");
        item.put("leadScore", row.getLeadScore() != null ? row.getLeadScore().toString() : "");
        item.put("leadGrade", dictText(row.getLeadGrade(), "marketing_lead_grade"));
        item.put("leadStatus", dictText(row.getLeadStatus(), "marketing_lead_status"));
        item.put("userName", row.getUserName() != null ? row.getUserName() : "");
        item.put("errorReason", errorReason);
        return item;
    }

    /**
     * 将编码转换为文字标签（用于明细展示）
     */
    private String dictText(String code, String dictType)
    {
        if (StringUtils.isEmpty(code)) { return ""; }
        String label = DictUtils.getDictLabel(dictType, code, "");
        return StringUtils.isNotEmpty(label) ? label : code;
    }

    // ====== P2: 无效线索 + 跟进时间 ======

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int invalidateLead(MkLead lead)
    {
        MkLead dbLead = mkLeadMapper.selectLeadById(lead.getLeadId());
        if (dbLead == null)
        {
            throw new ServiceException("线索不存在");
        }
        if ("4".equals(dbLead.getLeadStatus()))
        {
            throw new ServiceException("已转化的线索不能标记为无效");
        }
        lead.setLeadStatus("5");
        lead.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkLeadMapper.invalidateLead(lead);
        if (rows > 0)
        {
            String desc = "标记无效";
            if (lead.getIneffectiveReason() != null && !lead.getIneffectiveReason().isEmpty())
            {
                desc += "，原因：" + lead.getIneffectiveReason();
            }
            logLeadAction(lead.getLeadId(), "invalidate", desc);
        }
        return rows;
    }

    @Override
    public int updateLastFollowTime(Long leadId, Date followTime)
    {
        return mkLeadMapper.updateLastFollowTime(leadId, followTime, SecurityUtils.getUsername());
    }

    // ====== P3: 查重 + 自动评分 ======

    @Override
    public List<MkLead> checkDuplicate(String companyName, String contactPhone)
    {
        return mkLeadMapper.selectDuplicateLeads(companyName, contactPhone);
    }

    @Override
    public void autoScoreLead(MkLead lead)
    {
        int score = 0;
        // 企业规模加分
        if (StringUtils.isNotEmpty(lead.getCompanySize()))
        {
            switch (lead.getCompanySize())
            {
                case "5": score += 30; break; // 1000人以上
                case "4": score += 25; break; // 500-1000人
                case "3": score += 20; break; // 100-500人
                case "2": score += 15; break; // 50-100人
                case "1": score += 10; break; // 50人以下
            }
        }
        // 线索来源加分
        if (StringUtils.isNotEmpty(lead.getLeadSource()))
        {
            switch (lead.getLeadSource())
            {
                case "1": score += 20; break; // 客户介绍
                case "2": score += 15; break; // 展会活动
                case "3": score += 10; break; // 网络营销
                case "4": score += 5; break;  // 陌生拜访
                case "5": score += 18; break; // 老客户
                case "6": score += 8; break;  // 广告
            }
        }
        // 有需求描述加分
        if (StringUtils.isNotEmpty(lead.getRequirementDesc()))
        {
            score += 15;
        }
        // 有联系人电话加分
        if (StringUtils.isNotEmpty(lead.getContactPhone()))
        {
            score += 10;
        }
        // 有邮箱加分
        if (StringUtils.isNotEmpty(lead.getContactEmail()))
        {
            score += 5;
        }
        // 手动设置的评分优先，仅在评分为0时自动计算
        if (lead.getLeadScore() == null || lead.getLeadScore() == 0)
        {
            lead.setLeadScore(score);
        }
        else
        {
            score = lead.getLeadScore();
        }
        // 自动分级
        if (StringUtils.isEmpty(lead.getLeadGrade()) || "D".equals(lead.getLeadGrade()))
        {
            if (score >= 70)
            {
                lead.setLeadGrade("A");
            }
            else if (score >= 50)
            {
                lead.setLeadGrade("B");
            }
            else if (score >= 30)
            {
                lead.setLeadGrade("C");
            }
            else
            {
                lead.setLeadGrade("D");
            }
        }
    }

    @Override
    public List<MkLeadLog> selectLeadLogList(Long leadId)
    {
        return mkLeadLogMapper.selectLeadLogList(leadId);
    }
}
