package com.ruoyi.oa.service.impl;

import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.oa.domain.OaSchedule;
import com.ruoyi.oa.mapper.OaScheduleMapper;
import com.ruoyi.oa.service.IOaScheduleService;

/**
 * 日程安排Service业务层处理
 *
 * @author ruoyi
 */
@Service
public class OaScheduleServiceImpl implements IOaScheduleService
{
    @Autowired
    private OaScheduleMapper oaScheduleMapper;

    @Override
    public OaSchedule selectOaScheduleById(Long scheduleId) { return oaScheduleMapper.selectOaScheduleById(scheduleId); }

    @Override
    public List<OaSchedule> selectOaScheduleList(OaSchedule oaSchedule) { return oaScheduleMapper.selectOaScheduleList(oaSchedule); }

    @Override
    public int insertOaSchedule(OaSchedule oaSchedule)
    {
        checkTimeRange(oaSchedule);
        if (StringUtils.isEmpty(oaSchedule.getStatus()))
        {
            oaSchedule.setStatus("0");
        }
        if (StringUtils.isEmpty(oaSchedule.getAllDay()))
        {
            oaSchedule.setAllDay("0");
        }
        return oaScheduleMapper.insertOaSchedule(oaSchedule);
    }

    @Override
    public int updateOaSchedule(OaSchedule oaSchedule)
    {
        checkTimeRange(oaSchedule);
        return oaScheduleMapper.updateOaSchedule(oaSchedule);
    }

    @Override
    public int deleteOaScheduleByIds(Long[] scheduleIds) { return oaScheduleMapper.deleteOaScheduleByIds(scheduleIds); }

    @Override
    public int deleteOaScheduleById(Long scheduleId) { return oaScheduleMapper.deleteOaScheduleById(scheduleId); }

    /** 校验开始/结束时间合法性，全天日程自动补齐当天起止 */
    private void checkTimeRange(OaSchedule oaSchedule)
    {
        Date start = oaSchedule.getStartTime();
        Date end = oaSchedule.getEndTime();
        if (start == null)
        {
            throw new ServiceException("开始时间不能为空");
        }
        if ("1".equals(oaSchedule.getAllDay()))
        {
            if (end == null)
            {
                oaSchedule.setStartTime(DateUtils.parseDate(DateUtils.parseDateToStr("yyyy-MM-dd", start) + " 00:00:00"));
                oaSchedule.setEndTime(DateUtils.parseDate(DateUtils.parseDateToStr("yyyy-MM-dd", start) + " 23:59:59"));
            }
            return;
        }
        if (end != null && end.before(start))
        {
            throw new ServiceException("结束时间不能早于开始时间");
        }
    }
}
