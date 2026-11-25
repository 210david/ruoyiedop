package com.ruoyi.hr.service.impl;

import java.util.ArrayList;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.hr.domain.HrTrainingAttendee;
import com.ruoyi.hr.domain.HrTrainingCert;
import com.ruoyi.hr.domain.HrTrainingRecord;
import com.ruoyi.hr.mapper.HrTrainingAttendeeMapper;
import com.ruoyi.hr.mapper.HrTrainingCertMapper;
import com.ruoyi.hr.mapper.HrTrainingRecordMapper;
import com.ruoyi.hr.service.IHrTrainingAttendeeService;

@Service
public class HrTrainingAttendeeServiceImpl implements IHrTrainingAttendeeService
{
    @Autowired
    private HrTrainingAttendeeMapper hrTrainingAttendeeMapper;

    @Autowired
    private HrTrainingCertMapper hrTrainingCertMapper;

    @Autowired
    private HrTrainingRecordMapper hrTrainingRecordMapper;

    @Override
    public HrTrainingAttendee selectHrTrainingAttendeeById(Long attendeeId) { return hrTrainingAttendeeMapper.selectHrTrainingAttendeeById(attendeeId); }

    @Override
    public List<HrTrainingAttendee> selectHrTrainingAttendeeList(HrTrainingAttendee hrTrainingAttendee) { return hrTrainingAttendeeMapper.selectHrTrainingAttendeeList(hrTrainingAttendee); }

    @Override
    public int insertHrTrainingAttendee(HrTrainingAttendee hrTrainingAttendee)
    {
        checkDuplicate(hrTrainingAttendee.getRecordId(), hrTrainingAttendee.getUserId());
        int rows = hrTrainingAttendeeMapper.insertHrTrainingAttendee(hrTrainingAttendee);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int batchInsertAttendee(List<HrTrainingAttendee> attendeeList)
    {
        if (attendeeList == null || attendeeList.isEmpty())
        {
            throw new ServiceException("参训人员列表不能为空");
        }
        // 取第一条的 recordId 查询已存在的用户
        Long recordId = attendeeList.get(0).getRecordId();
        List<Long> existingUserIds = hrTrainingAttendeeMapper.selectExistingUserIdsByRecordId(recordId);
        // 过滤掉已存在的用户
        List<HrTrainingAttendee> toInsert = attendeeList.stream()
                .filter(a -> a.getUserId() != null && !existingUserIds.contains(a.getUserId()))
                .collect(Collectors.toList());
        if (toInsert.isEmpty())
        {
            throw new ServiceException("所选人员均已存在于此培训记录中");
        }
        int rows = hrTrainingAttendeeMapper.batchInsertAttendee(toInsert);
        if (toInsert.size() < attendeeList.size())
        {
            throw new ServiceException("部分人员已存在，已跳过 " + (attendeeList.size() - toInsert.size()) + " 人，成功添加 " + rows + " 人");
        }
        return rows;
    }

    @Override
    public int updateHrTrainingAttendee(HrTrainingAttendee hrTrainingAttendee)
    {
        int rows = hrTrainingAttendeeMapper.updateHrTrainingAttendee(hrTrainingAttendee);
        // 考试合格时自动生成证书
        if ("1".equals(hrTrainingAttendee.getIsPass()) && hrTrainingAttendee.getUserId() != null && hrTrainingAttendee.getRecordId() != null)
        {
            autoGenerateCert(hrTrainingAttendee);
        }
        return rows;
    }

    @Override
    public int deleteHrTrainingAttendeeByIds(Long[] attendeeIds) { return hrTrainingAttendeeMapper.deleteHrTrainingAttendeeByIds(attendeeIds); }

    @Override
    public int deleteHrTrainingAttendeeById(Long attendeeId) { return hrTrainingAttendeeMapper.deleteHrTrainingAttendeeById(attendeeId); }

    @Override
    public List<HrTrainingAttendee> selectHoursStatistics(HrTrainingAttendee hrTrainingAttendee) { return hrTrainingAttendeeMapper.selectHoursStatistics(hrTrainingAttendee); }

@Override
@Transactional(rollbackFor = Exception.class)
    public AjaxResult importAttendee(List<HrTrainingAttendee> list, boolean updateSupport, String operName)
{
        if (list == null || list.isEmpty())
        {
            return AjaxResult.error("导入数据不能为空");
        }
        int successNum = 0;
        int failureNum = 0;
        List<Map<String, Object>> successList = new ArrayList<>();
        List<Map<String, Object>> failureList = new ArrayList<>();
        for (HrTrainingAttendee attendee : list)
        {
            try
            {
                // 字典类字段合法性校验
                validateDictFields(attendee);
                // 检查重复
                if (attendee.getRecordId() != null && attendee.getUserId() != null)
                {
                    HrTrainingAttendee existing = hrTrainingAttendeeMapper.checkDuplicate(attendee.getRecordId(), attendee.getUserId());
                    if (existing != null)
                    {
                        if (updateSupport)
                        {
                            attendee.setAttendeeId(existing.getAttendeeId());
                            hrTrainingAttendeeMapper.updateHrTrainingAttendee(attendee);
                            successNum++;
                            successList.add(buildSuccessItem(attendee, "更新成功"));
                            continue;
                        }
                        else
                        {
                            failureNum++;
                            failureList.add(buildFailureItem(attendee, "参训人员已存在，未勾选更新选项"));
                            continue;
                        }
                    }
                }
                attendee.setCreateBy(operName);
                hrTrainingAttendeeMapper.insertHrTrainingAttendee(attendee);
                successNum++;
                successList.add(buildSuccessItem(attendee, "导入成功"));
            }
            catch (Exception e)
            {
                failureNum++;
                String errMsg = e.getMessage();
                if (errMsg != null && errMsg.length() > 200) { errMsg = errMsg.substring(0, 200) + "..."; }
                failureList.add(buildFailureItem(attendee, errMsg != null ? errMsg : "未知错误"));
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
     * 校验字典类字段：签到状态、是否合格
     */
    private void validateDictFields(HrTrainingAttendee row)
    {
        // 签到状态（readConverterExp: 0=未签到,1=已签到,2=请假）
        validateConverterField("签到状态", row.getSignInStatus(), "0=未签到,1=已签到,2=请假");
        // 是否合格（readConverterExp: 0=不合格,1=合格）
        validateConverterField("是否合格", row.getIsPass(), "0=不合格,1=合格");
        // 考试分数校验
        if (row.getExamScore() != null && row.getExamScore().compareTo(java.math.BigDecimal.ZERO) < 0)
        {
            throw new RuntimeException("考试分数不能为负数");
        }
    }

    private void validateConverterField(String fieldLabel, String value, String converterExp)
    {
        if (StringUtils.isNotEmpty(value))
        {
            String label = ExcelUtil.convertByExp(value, converterExp, ",");
            if (StringUtils.isEmpty(label))
            {
                throw new RuntimeException(fieldLabel + "值不合法，请填写文字描述");
            }
        }
    }

    /**
     * 构建成功明细项
     */
    private Map<String, Object> buildSuccessItem(HrTrainingAttendee row, String result)
    {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("userName", row.getUserName() != null ? row.getUserName() : "");
        item.put("deptName", row.getDeptName() != null ? row.getDeptName() : "");
        item.put("signInStatus", dictText(row.getSignInStatus(), "0=未签到,1=已签到,2=请假"));
        item.put("signInTime", row.getSignInTime() != null ? row.getSignInTime().toString() : "");
        item.put("signInMethod", row.getSignInMethod() != null ? row.getSignInMethod() : "");
        item.put("examScore", row.getExamScore() != null ? row.getExamScore().toString() : "");
        item.put("isPass", dictText(row.getIsPass(), "0=不合格,1=合格"));
        item.put("examTime", row.getExamTime() != null ? row.getExamTime().toString() : "");
        item.put("result", result);
        return item;
    }

    /**
     * 构建失败明细项（列与导入模板对齐）
     */
    private Map<String, Object> buildFailureItem(HrTrainingAttendee row, String errorReason)
    {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("userName", row.getUserName() != null ? row.getUserName() : "");
        item.put("deptName", row.getDeptName() != null ? row.getDeptName() : "");
        item.put("signInStatus", dictText(row.getSignInStatus(), "0=未签到,1=已签到,2=请假"));
        item.put("signInTime", row.getSignInTime() != null ? row.getSignInTime().toString() : "");
        item.put("signInMethod", row.getSignInMethod() != null ? row.getSignInMethod() : "");
        item.put("examScore", row.getExamScore() != null ? row.getExamScore().toString() : "");
        item.put("isPass", dictText(row.getIsPass(), "0=不合格,1=合格"));
        item.put("examTime", row.getExamTime() != null ? row.getExamTime().toString() : "");
        item.put("errorReason", errorReason);
        return item;
    }

    /**
     * 将编码转换为文字标签（用于明细展示）
     */
    private String dictText(String code, String converterExp)
    {
        if (StringUtils.isEmpty(code)) { return ""; }
        String label = ExcelUtil.convertByExp(code, converterExp, ",");
        return StringUtils.isNotEmpty(label) ? label : code;
    }

    /** 检查同一培训记录下是否已存在该用户 */
    private void checkDuplicate(Long recordId, Long userId)
    {
        if (recordId != null && userId != null)
        {
            HrTrainingAttendee existing = hrTrainingAttendeeMapper.checkDuplicate(recordId, userId);
            if (existing != null)
            {
                throw new ServiceException("该用户已存在于此培训记录的参训人员中，请勿重复添加");
            }
        }
    }

@SuppressWarnings("unchecked")
@Override
@Transactional(rollbackFor = Exception.class)
public int batchUpdateExamScore(Map<String, Object> payload)
{
        List<?> rawIds = (List<?>) payload.get("attendeeIds");
        if (rawIds == null || rawIds.isEmpty())
        {
            throw new ServiceException("请选择需要维护成绩的参训人员");
        }
        List<Long> attendeeIds = new ArrayList<>();
        for (Object id : rawIds)
        {
            if (id instanceof Number)
            {
                attendeeIds.add(((Number) id).longValue());
            }
            else
            {
                attendeeIds.add(Long.valueOf(id.toString()));
            }
        }
        String isPass = (String) payload.get("isPass");
        if (isPass == null || isPass.isEmpty())
        {
            isPass = "1"; // 默认合格
        }
        Object examScoreObj = payload.get("examScore");
        java.math.BigDecimal examScore = null;
        if (examScoreObj != null)
        {
            try
            {
                examScore = new java.math.BigDecimal(examScoreObj.toString());
            }
            catch (NumberFormatException e)
            {
                throw new ServiceException("考试分数格式不正确");
            }
        }
        String examTimeStr = (String) payload.get("examTime");
        Date examTime = null;
        if (examTimeStr != null && !examTimeStr.isEmpty())
        {
            try
            {
                examTime = new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss").parse(examTimeStr);
            }
            catch (Exception e)
            {
                throw new ServiceException("考试时间格式不正确");
            }
        }
        int rows = hrTrainingAttendeeMapper.batchUpdateExamScore(
                attendeeIds.toArray(new Long[0]), isPass, examScore, examTime);
        // 考试合格时自动生成证书
        if ("1".equals(isPass))
        {
            for (Long attendeeId : attendeeIds)
            {
                HrTrainingAttendee attendee = hrTrainingAttendeeMapper.selectHrTrainingAttendeeById(attendeeId);
                if (attendee != null && attendee.getUserId() != null && attendee.getRecordId() != null)
                {
                    attendee.setIsPass(isPass);
                    attendee.setExamScore(examScore);
                    autoGenerateCert(attendee);
                }
            }
        }
        return rows;
    }

    /** 考试合格后自动生成证书 */
    private void autoGenerateCert(HrTrainingAttendee attendee)
    {
        // 检查是否已存在相同 recordId + userId 的证书
        HrTrainingCert existingCert = hrTrainingCertMapper.selectByRecordIdAndUserId(attendee.getRecordId(), attendee.getUserId());
        if (existingCert != null)
        {
            return; // 已存在证书，不重复生成
        }
        // 查询培训记录获取课程信息
        HrTrainingRecord record = hrTrainingRecordMapper.selectHrTrainingRecordById(attendee.getRecordId());
        // 构建证书对象
        HrTrainingCert cert = new HrTrainingCert();
        cert.setCertNo("CERT-" + System.currentTimeMillis());
        cert.setCertName(record != null ? record.getCourseName() + "合格证书" : "培训合格证书");
        cert.setCertType("1"); // 默认类型：培训合格证
        cert.setUserId(attendee.getUserId());
        cert.setUserName(attendee.getUserName());
        cert.setDeptId(attendee.getDeptId());
        cert.setDeptName(attendee.getDeptName());
        cert.setRecordId(attendee.getRecordId());
        cert.setCourseId(record != null ? record.getCourseId() : null);
        cert.setIssueDate(new Date());
        cert.setIssueOrg("安全生产管理部");
        cert.setStatus("0"); // 正常
        cert.setCreateBy(attendee.getUpdateBy() != null ? attendee.getUpdateBy() : attendee.getCreateBy());
        cert.setRemark("考试合格自动生成，分数：" + attendee.getExamScore());
        hrTrainingCertMapper.insertHrTrainingCert(cert);
    }
}
