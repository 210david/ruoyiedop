package com.ruoyi.oa.mapper;

import java.util.List;
import com.ruoyi.oa.domain.OaMeeting;

public interface OaMeetingMapper
{
    public OaMeeting selectOaMeetingById(Long meetingId);

    public OaMeeting selectOaMeetingByTitle(String title);

    public List<OaMeeting> selectOaMeetingList(OaMeeting oaMeeting);

    public int insertOaMeeting(OaMeeting oaMeeting);

    public int updateOaMeeting(OaMeeting oaMeeting);

    public int deleteOaMeetingByIds(Long[] meetingIds);

    public int deleteOaMeetingById(Long meetingId);
}
