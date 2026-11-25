package com.ruoyi.hr.mapper;

import java.util.List;
import com.ruoyi.hr.domain.HrTrainingCourse;

public interface HrTrainingCourseMapper {
    public HrTrainingCourse selectHrTrainingCourseById(Long courseId);
    public List<HrTrainingCourse> selectHrTrainingCourseList(HrTrainingCourse hrTrainingCourse);
    public int insertHrTrainingCourse(HrTrainingCourse hrTrainingCourse);
    public int updateHrTrainingCourse(HrTrainingCourse hrTrainingCourse);
    public int deleteHrTrainingCourseByIds(Long[] courseIds);
    public int deleteHrTrainingCourseById(Long courseId);
}
