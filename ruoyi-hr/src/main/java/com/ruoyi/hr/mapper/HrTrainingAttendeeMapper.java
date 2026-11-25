package com.ruoyi.hr.mapper;

import java.math.BigDecimal;
import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.hr.domain.HrTrainingAttendee;

public interface HrTrainingAttendeeMapper {
    public HrTrainingAttendee selectHrTrainingAttendeeById(Long attendeeId);
    public List<HrTrainingAttendee> selectHrTrainingAttendeeList(HrTrainingAttendee hrTrainingAttendee);
    public int insertHrTrainingAttendee(HrTrainingAttendee hrTrainingAttendee);
    public int updateHrTrainingAttendee(HrTrainingAttendee hrTrainingAttendee);
    public int deleteHrTrainingAttendeeByIds(Long[] attendeeIds);
    public int deleteHrTrainingAttendeeById(Long attendeeId);
    public int batchInsertAttendee(List<HrTrainingAttendee> attendeeList);
    /** 学时统计：按用户聚合查询 */
    public List<HrTrainingAttendee> selectHoursStatistics(HrTrainingAttendee hrTrainingAttendee);
    /** 检查同一培训记录下是否已存在该用户 */
    public HrTrainingAttendee checkDuplicate(@Param("recordId") Long recordId, @Param("userId") Long userId);
    /** 根据培训记录ID查询已存在的用户ID列表 */
    public List<Long> selectExistingUserIdsByRecordId(@Param("recordId") Long recordId);
    /** 批量更新考试成绩 */
    public int batchUpdateExamScore(@Param("attendeeIds") Long[] attendeeIds, @Param("isPass") String isPass, @Param("examScore") BigDecimal examScore, @Param("examTime") java.util.Date examTime);
}
