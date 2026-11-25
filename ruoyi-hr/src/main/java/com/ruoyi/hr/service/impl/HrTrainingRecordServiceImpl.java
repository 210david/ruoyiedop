package com.ruoyi.hr.service.impl;

import com.ruoyi.common.annotation.DataScope;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.hr.domain.HrTrainingRecord;
import com.ruoyi.hr.mapper.HrTrainingRecordMapper;
import com.ruoyi.hr.service.IHrTrainingRecordService;

@Service
public class HrTrainingRecordServiceImpl implements IHrTrainingRecordService
{
    @Autowired
    private HrTrainingRecordMapper hrTrainingRecordMapper;

    @Override
    public HrTrainingRecord selectHrTrainingRecordById(Long recordId) { return hrTrainingRecordMapper.selectHrTrainingRecordById(recordId); }

    @Override
    @DataScope(deptAlias = "hr_training_record")
    public List<HrTrainingRecord> selectHrTrainingRecordList(HrTrainingRecord hrTrainingRecord) { return hrTrainingRecordMapper.selectHrTrainingRecordList(hrTrainingRecord); }

    @Override
    public int insertHrTrainingRecord(HrTrainingRecord hrTrainingRecord) { return hrTrainingRecordMapper.insertHrTrainingRecord(hrTrainingRecord); }

    @Override
    public int updateHrTrainingRecord(HrTrainingRecord hrTrainingRecord) { return hrTrainingRecordMapper.updateHrTrainingRecord(hrTrainingRecord); }

    @Override
    public int deleteHrTrainingRecordByIds(Long[] recordIds) { return hrTrainingRecordMapper.deleteHrTrainingRecordByIds(recordIds); }

    @Override
    public int deleteHrTrainingRecordById(Long recordId) { return hrTrainingRecordMapper.deleteHrTrainingRecordById(recordId); }
}