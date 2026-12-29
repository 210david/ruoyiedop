package com.ruoyi.dms.mapper;

import java.util.List;
import com.ruoyi.dms.domain.DmsSparePartRecord;

public interface DmsSparePartRecordMapper
{
    public List<DmsSparePartRecord> selectRecordList(DmsSparePartRecord record);
    public int insertRecord(DmsSparePartRecord record);

    /** 查询当天最大单号，用于自动生成 */
    public String selectLastDocumentCode(String prefix);

    /** 批量删除出入库记录 */
    public int deleteRecordByIds(Long[] recordIds);

    /** 查询单条出入库记录 */
    public DmsSparePartRecord selectRecordById(Long recordId);

    /** 修改出入库记录 */
    public int updateRecord(DmsSparePartRecord record);

    /** 出库记录按类型（moveType 1工单领用/2调拨/3报废/4盘点调整）分组计数（2026-12-21） */
    public java.util.List<java.util.Map<String, Object>> countByMoveType();
}
