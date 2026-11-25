package com.ruoyi.oa.service.impl;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DictUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.oa.domain.OaMeeting;
import com.ruoyi.oa.mapper.OaMeetingMapper;
import com.ruoyi.oa.service.IOaMeetingService;

@Service
public class OaMeetingServiceImpl implements IOaMeetingService
{
    @Autowired
    private OaMeetingMapper oaMeetingMapper;

    @Override
    public OaMeeting selectOaMeetingById(Long meetingId) { return oaMeetingMapper.selectOaMeetingById(meetingId); }

    @Override
    public List<OaMeeting> selectOaMeetingList(OaMeeting oaMeeting) { return oaMeetingMapper.selectOaMeetingList(oaMeeting); }

    @Override
    public int insertOaMeeting(OaMeeting oaMeeting)
    {
        validateTime(oaMeeting);
        return oaMeetingMapper.insertOaMeeting(oaMeeting);
    }

    @Override
    public int updateOaMeeting(OaMeeting oaMeeting)
    {
        validateTime(oaMeeting);
        return oaMeetingMapper.updateOaMeeting(oaMeeting);
    }

    @Override
    public int deleteOaMeetingByIds(Long[] meetingIds) { return oaMeetingMapper.deleteOaMeetingByIds(meetingIds); }

    @Override
    public AjaxResult importMeeting(List<OaMeeting> meetingList, boolean updateSupport, String operName)
    {
        if (StringUtils.isEmpty(meetingList))
        {
            throw new ServiceException("导入会议数据不能为空！");
        }
        int successNum = 0;
        int failureNum = 0;
        List<Map<String, Object>> successList = new ArrayList<>();
        List<Map<String, Object>> failureList = new ArrayList<>();
        for (OaMeeting meeting : meetingList)
        {
            try
            {
                if (StringUtils.isEmpty(meeting.getTitle()))
                {
                    throw new ServiceException("会议主题不能为空");
                }
                if (meeting.getStartTime() != null && meeting.getEndTime() != null
                        && meeting.getEndTime().before(meeting.getStartTime()))
                {
                    throw new ServiceException("结束时间不能早于开始时间");
                }
                if (StringUtils.isEmpty(meeting.getStatus()))
                {
                    meeting.setStatus("0");
                }
                else if (StringUtils.isEmpty(DictUtils.getDictLabel("oa_meeting_status", meeting.getStatus())))
                {
                    throw new ServiceException("会议状态【" + meeting.getStatus() + "】不存在");
                }
                OaMeeting exist = oaMeetingMapper.selectOaMeetingByTitle(meeting.getTitle());
                if (exist != null)
                {
                    if (!updateSupport)
                    {
                        throw new ServiceException("会议主题【" + meeting.getTitle() + "】已存在");
                    }
                    meeting.setMeetingId(exist.getMeetingId());
                    meeting.setUpdateBy(operName);
                    oaMeetingMapper.updateOaMeeting(meeting);
                    successNum++;
                    successList.add(buildItem(meeting.getTitle(), "更新成功"));
                }
                else
                {
                    meeting.setCreateBy(operName);
                    oaMeetingMapper.insertOaMeeting(meeting);
                    successNum++;
                    successList.add(buildItem(meeting.getTitle(), "新增成功"));
                }
            }
            catch (Exception e)
            {
                failureNum++;
                failureList.add(buildItem(meeting.getTitle(), e.getMessage()));
            }
        }
        return importResult("会议记录", successNum, failureNum, successList, failureList);
    }

    private void validateTime(OaMeeting meeting)
    {
        if (meeting.getStartTime() != null && meeting.getEndTime() != null
                && meeting.getEndTime().before(meeting.getStartTime()))
        {
            throw new ServiceException("结束时间不能早于开始时间");
        }
    }

    private Map<String, Object> buildItem(String name, String msg)
    {
        java.util.Map<String, Object> item = new java.util.LinkedHashMap<>();
        item.put("title", name);
        item.put("result", msg.contains("成功") ? msg : "导入失败");
        item.put("errorReason", msg.contains("成功") ? "" : msg);
        return item;
    }

    private AjaxResult importResult(String label, int successNum, int failureNum,
                                    List<Map<String, Object>> successList, List<Map<String, Object>> failureList)
    {
        Map<String, Object> data = new java.util.LinkedHashMap<>();
        data.put("successNum", successNum);
        data.put("failureNum", failureNum);
        data.put("successList", successList);
        data.put("failureList", failureList);
        String msg = label + "导入完成：成功 " + successNum + " 条，失败 " + failureNum + " 条";
        return AjaxResult.success(msg, data);
    }
}
