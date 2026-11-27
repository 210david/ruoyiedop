package com.ruoyi.oa.mapper;

import java.util.List;
import com.ruoyi.oa.domain.OaSchedule;

/**
 * 日程安排Mapper接口
 *
 * @author ruoyi
 */
public interface OaScheduleMapper
{
    public OaSchedule selectOaScheduleById(Long scheduleId);

    public List<OaSchedule> selectOaScheduleList(OaSchedule oaSchedule);

    public int insertOaSchedule(OaSchedule oaSchedule);

    public int updateOaSchedule(OaSchedule oaSchedule);

    public int deleteOaScheduleById(Long scheduleId);

    public int deleteOaScheduleByIds(Long[] scheduleIds);
}
