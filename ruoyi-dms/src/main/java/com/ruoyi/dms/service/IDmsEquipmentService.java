package com.ruoyi.dms.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.dms.domain.DmsEquipment;

public interface IDmsEquipmentService
{
    public List<DmsEquipment> selectEquipmentList(DmsEquipment equipment);
    public DmsEquipment selectEquipmentById(Long equipmentId);
    public int insertEquipment(DmsEquipment equipment);
    public int updateEquipment(DmsEquipment equipment);
    public int deleteEquipmentByIds(Long[] equipmentIds);

    /**
     * 导入设备台账数据
     *
     * @param equipmentList 设备数据列表
     * @param isUpdateSupport 是否更新已存在的设备
     * @param updateKey 更新匹配字段（equipmentName=名称, equipmentCode=设备编号, assetCode=资产编号, serialNumber=序列号）
     * @param operName 操作人
     * @return 导入结果（含成功/失败明细）
     */
    public AjaxResult importEquipment(List<DmsEquipment> equipmentList, Boolean isUpdateSupport, String updateKey, String operName);

    /** 设备状态分布计数（移动端台账页，2026-12-21） */
    public Map<String, Object> countByStatus();

    /**
     * 批量取设备卡底提示（移动端台账页 eq-foot）：
     * 报修未闭环天数 / 本月点检次数 / 最近一次点检日期与结论
     *
     * @param equipmentIds 设备 ID 列表（当前页）
     */
    public Map<Long, Map<String, Object>> selectCardHints(List<Long> equipmentIds);

    /** 单设备履历计数：点检/保养/维修（移动端设备详情 hero） */
    public Map<String, Object> selectHistCounts(Long equipmentId);
}
