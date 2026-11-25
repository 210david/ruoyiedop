package com.ruoyi.hr.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.hr.domain.HrTrainingCourse;
import com.ruoyi.hr.mapper.HrTrainingCourseMapper;
import com.ruoyi.hr.service.IHrTrainingCourseService;

@Service
public class HrTrainingCourseServiceImpl implements IHrTrainingCourseService
{
    @Autowired
    private HrTrainingCourseMapper hrTrainingCourseMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public HrTrainingCourse selectHrTrainingCourseById(Long courseId) { return hrTrainingCourseMapper.selectHrTrainingCourseById(courseId); }

    @Override
    public List<HrTrainingCourse> selectHrTrainingCourseList(HrTrainingCourse hrTrainingCourse) { return hrTrainingCourseMapper.selectHrTrainingCourseList(hrTrainingCourse); }

    @Override
    public int insertHrTrainingCourse(HrTrainingCourse hrTrainingCourse) {
        if (StringUtils.isEmpty(hrTrainingCourse.getCourseCode())) {
            hrTrainingCourse.setCourseCode(mkNumberRuleService.generateNumber("hr_training_course"));
        }
        return hrTrainingCourseMapper.insertHrTrainingCourse(hrTrainingCourse); }

    @Override
    public int updateHrTrainingCourse(HrTrainingCourse hrTrainingCourse) { return hrTrainingCourseMapper.updateHrTrainingCourse(hrTrainingCourse); }

    @Override
    public int deleteHrTrainingCourseByIds(Long[] courseIds) { return hrTrainingCourseMapper.deleteHrTrainingCourseByIds(courseIds); }

    @Override
    public int deleteHrTrainingCourseById(Long courseId) { return hrTrainingCourseMapper.deleteHrTrainingCourseById(courseId); }
}
