package com.ruoyi.oa.service;

import java.util.List;
import com.ruoyi.oa.domain.OaSchedule;

/**
 * 日程安排Service接口
 *
 * @author ruoyi
 */
public interface IOaScheduleService
{
    public OaSchedule selectOaScheduleById(Long scheduleId);

    public List<OaSchedule> selectOaScheduleList(OaSchedule oaSchedule);

    public int insertOaSchedule(OaSchedule oaSchedule);

    public int updateOaSchedule(OaSchedule oaSchedule);

    public int deleteOaScheduleByIds(Long[] scheduleIds);

    public int deleteOaScheduleById(Long scheduleId);
}
