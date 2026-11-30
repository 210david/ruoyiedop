package com.ruoyi.pms.mapper;

import java.math.BigDecimal;
import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.pms.domain.PmsReturn;
import com.ruoyi.pms.domain.PmsReturnDetail;

/**
 * 退货 Mapper
 *
 * @author ruoyi
 */
public interface PmsReturnMapper
{
    public List<PmsReturn> selectReturnList(PmsReturn pmsReturn);
    public PmsReturn selectReturnById(Long returnId);
    public int insertReturn(PmsReturn pmsReturn);
    public int updateReturn(PmsReturn pmsReturn);
    public int deleteReturnByIds(Long[] returnIds);
    public List<PmsReturnDetail> selectReturnDetailByReturnId(Long returnId);
    public int insertReturnDetail(PmsReturnDetail detail);
    public int deleteReturnDetailByReturnId(Long returnId);

    /**
     * 查询存在进行中退货单的采购订单ID列表
     * 进行中 = 状态为草稿(0)、待审批(1)、已审批(2)、已驳回(5)
     * 用于前端过滤，避免同一订单同时存在多个进行中的退货单
     */
    public List<Long> selectInProgressReturnOrderIds();

    /**
     * 统计同一收货单下进行中的退货单数量
     * 进行中 = 状态为草稿(0)、待审批(1)、已审批(2)、已驳回(5)
     * 用于收货单维度校验：一张收货单同一时间只允许存在一个进行中的退货单
     * （一个采购订单可分批多次收货，各收货单的不合格品可各自独立退货）
     */
    public int countInProgressReturnByReceiveId(Long receiveId);

    // ==================== 一键退货出库（参考销售退货一键入库） ====================

    /** 查询物料在指定仓库的可出库存批次（FEFO 顺序，数量>0） */
    public List<java.util.Map<String, Object>> selectAvailableBatches(@Param("materialId") Long materialId,
                                                                      @Param("warehouseId") Long warehouseId);

    /** 按批次扣减库存（带余量校验） */
    public int deductBatchStock(@Param("inventoryId") Long inventoryId, @Param("qty") BigDecimal qty,
                                @Param("operName") String operName);

    /** 负库存政策：空批次行无条件扣减，允许扣成负数 */
    public int deductNegativeStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                                   @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 负库存政策：无空批次行时插入负数库存行 */
    public int insertNegativeStock(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                                   @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 一键退货出库库存流水（change_type=return_out，change_qty 记负数） */
    public int insertReturnInventoryLog(@Param("materialId") Long materialId, @Param("warehouseId") Long warehouseId,
                                        @Param("batchNo") String batchNo, @Param("changeType") String changeType,
                                        @Param("qty") BigDecimal qty, @Param("refOrderType") String refOrderType,
                                        @Param("refOrderNo") String refOrderNo, @Param("operName") String operName,
                                        @Param("remarkTxt") String remarkTxt);

    /** 退货出库单标记已完成（status=3 + 完成时间） */
    public int completeOutboundOrder(@Param("outboundOrderId") Long outboundOrderId, @Param("operName") String operName);

    /** 退货出库单明细实拣=计划 */
    public int completeOutboundOrderDetails(@Param("outboundOrderId") Long outboundOrderId);

    /** 退货出库时将出库单头仓库同步为实际扣减仓库 */
    public int updateOutboundWarehouse(@Param("outboundOrderId") Long outboundOrderId,
                                       @Param("warehouseId") Long warehouseId,
                                       @Param("operName") String operName);

    /** 补建已完成退货出库单（审批时未生成出库单的场景） */
    public int insertReturnOutboundHead(@Param("orderNo") String orderNo, @Param("warehouseId") Long warehouseId,
                                        @Param("totalQty") BigDecimal totalQty, @Param("remark") String remark,
                                        @Param("operName") String operName);

    /** 补建退货出库单明细（plan=pick=qty） */
    public int insertReturnOutboundDetail(@Param("orderId") Long orderId, @Param("materialId") Long materialId,
                                          @Param("materialCode") String materialCode, @Param("materialName") String materialName,
                                          @Param("specModel") String specModel, @Param("unit") String unit,
                                          @Param("qty") BigDecimal qty, @Param("operName") String operName);

    /** 按单号查出库单ID */
    public Long selectOutboundIdByNo(String orderNo);
}
