package com.ruoyi.hr.service;

import java.util.List;
import com.ruoyi.hr.domain.HrTrainingRecord;

public interface IHrTrainingRecordService {
    public HrTrainingRecord selectHrTrainingRecordById(Long recordId);
    public List<HrTrainingRecord> selectHrTrainingRecordList(HrTrainingRecord hrTrainingRecord);
    public int insertHrTrainingRecord(HrTrainingRecord hrTrainingRecord);
    public int updateHrTrainingRecord(HrTrainingRecord hrTrainingRecord);
    public int deleteHrTrainingRecordByIds(Long[] recordIds);
    public int deleteHrTrainingRecordById(Long recordId);
}