package com.ruoyi.mms.mapper;

import java.util.List;
import java.util.Map;
import com.ruoyi.mms.domain.MmsRoll;

/**
 * 卷级明细 Mapper
 *
 * @author ruoyi
 */
public interface MmsRollMapper
{
    public List<MmsRoll> selectRollList(MmsRoll roll);
    public MmsRoll selectRollById(Long id);
    public MmsRoll selectRollByCode(String rollCode);
    public MmsRoll selectRollByIdemKey(Map<String, Object> idemKey);
    public List<MmsRoll> selectRollsByWorkOrderId(Long workOrderId);
    public MmsRoll selectRollByAuthNo(String authNo);
    public int insertRoll(MmsRoll roll);
    public int updateRoll(MmsRoll roll);
    /** 重量字段保护性更新：仅允许指定列（作废重称/授权/打印/入库回填等场景） */
    public int updateRollStatus(MmsRoll roll);
    public int bindFinishId(Map<String, Object> bind);
    public Map<String, Object> summarizeByWorkOrderId(Long workOrderId);
    /** 物料档案皮重/参考长度（wms_material，维护入口=物料档案；称重任务下发用） */
    /** 工单已称卷数（不含作废卷，进度显示用） */
    public int selectRolledCount(Long workOrderId);
    public Map<String, Object> selectMaterialTare(@org.apache.ibatis.annotations.Param("materialId") Long materialId);
}
