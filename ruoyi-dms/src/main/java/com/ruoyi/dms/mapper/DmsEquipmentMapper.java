package com.ruoyi.dms.mapper;

import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.dms.domain.DmsEquipment;

public interface DmsEquipmentMapper
{
    public List<DmsEquipment> selectEquipmentList(DmsEquipment equipment);
    public DmsEquipment selectEquipmentById(Long equipmentId);
    public DmsEquipment selectEquipmentByCode(String equipmentCode);
    public int insertEquipment(DmsEquipment equipment);
    public int updateEquipment(DmsEquipment equipment);
    public int deleteEquipmentByIds(Long[] equipmentIds);

    /** 按设备状态分组计数（移动端台账页状态分布，2026-12-21） */
    public List<Map<String, Object>> countEquipmentByStatus();

    /** 批量查询设备未闭环报修单首建时间（台账卡底「报修 N 天未闭环」） */
    public List<Map<String, Object>> selectRepairOpenInfo(@Param("equipmentIds") List<Long> equipmentIds);

    /** 本月已完成点检任务（含路线设备集与结果，用于「本月点检 N 次」） */
    public List<Map<String, Object>> selectMonthInspectionTasks();

    /** 最近已完成的点检任务（倒序截断，用于「最近一次点检结论」） */
    public List<Map<String, Object>> selectRecentInspectionTasks(@Param("limit") int limit);

    /** 单设备履历计数：点检/保养/维修（设备详情 hero） */
    public Map<String, Object> selectEquipmentHistCounts(@Param("equipmentId") Long equipmentId);

    /** 批量查设备状态与更新时间（台账卡底「停用 N 天」按 update_time 近似，2026-12-21） */
    public List<Map<String, Object>> selectEquipmentStatusInfo(@Param("equipmentIds") List<Long> equipmentIds);
}
