package com.ruoyi.wms.mapper;

import java.util.List;
import com.ruoyi.wms.domain.WmsWarehouse;

public interface WmsWarehouseMapper
{
    /** 查询所有节点（树形列表） */
    public List<WmsWarehouse> selectWarehouseList(WmsWarehouse warehouse);

    /** 按ID查询 */
    public WmsWarehouse selectWarehouseById(Long warehouseId);

    /** 统计仓库下有效仓位（node_type=3）数量 */
    public int countLocationsByWarehouseId(Long warehouseId);

    /** 查询子节点数量 */
    public int countChildByParentId(Long parentId);

    /** 查询直接子节点列表（编码级联更新用） */
    public java.util.List<WmsWarehouse> selectChildByParentId(Long parentId);

    /** 统计仓库下挂在真实库位的库存行数 */
    public int countLocationInventory(Long warehouseId);

    /** 新增 */
    public int insertWarehouse(WmsWarehouse warehouse);

    /** 修改 */
    public int updateWarehouse(WmsWarehouse warehouse);

    /** 逻辑删除（含子节点） */
    public int deleteWarehouseByIds(Long[] warehouseIds);

    /** 查询某父节点下同类型最大编码后缀 */
    public String selectMaxCodeByParent(Long parentId, String nodeType);

    /** 仓库编码唯一性校验（返回重复数量，excludeId 编辑时排除自身，可为 null） */
    public Long checkWarehouseCodeUnique(@org.apache.ibatis.annotations.Param("warehouseCode") String warehouseCode, @org.apache.ibatis.annotations.Param("excludeId") Long excludeId);
}
