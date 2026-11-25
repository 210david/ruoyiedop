package com.ruoyi.oa.service;

import java.util.List;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.oa.domain.OaMeeting;

public interface IOaMeetingService
{
    public OaMeeting selectOaMeetingById(Long meetingId);

    public List<OaMeeting> selectOaMeetingList(OaMeeting oaMeeting);

    public int insertOaMeeting(OaMeeting oaMeeting);

    public int updateOaMeeting(OaMeeting oaMeeting);

    public int deleteOaMeetingByIds(Long[] meetingIds);

    public AjaxResult importMeeting(List<OaMeeting> meetingList, boolean updateSupport, String operName);
}
