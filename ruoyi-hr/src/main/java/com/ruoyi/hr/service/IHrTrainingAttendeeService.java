package com.ruoyi.hr.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.hr.domain.HrTrainingAttendee;

public interface IHrTrainingAttendeeService {
    public HrTrainingAttendee selectHrTrainingAttendeeById(Long attendeeId);
    public List<HrTrainingAttendee> selectHrTrainingAttendeeList(HrTrainingAttendee hrTrainingAttendee);
    public int insertHrTrainingAttendee(HrTrainingAttendee hrTrainingAttendee);
    public int batchInsertAttendee(List<HrTrainingAttendee> attendeeList);
    public int updateHrTrainingAttendee(HrTrainingAttendee hrTrainingAttendee);
    public int deleteHrTrainingAttendeeByIds(Long[] attendeeIds);
    public int deleteHrTrainingAttendeeById(Long attendeeId);
    /** 学时统计：按用户聚合查询 */
    public List<HrTrainingAttendee> selectHoursStatistics(HrTrainingAttendee hrTrainingAttendee);
    /** 导入参训人员 */
    public AjaxResult importAttendee(List<HrTrainingAttendee> list, boolean updateSupport, String operName);
    /** 批量维护考试成绩 */
    public int batchUpdateExamScore(Map<String, Object> payload);
}
