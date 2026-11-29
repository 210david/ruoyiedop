package com.ruoyi.pms.service;

import java.util.List;
import com.ruoyi.pms.domain.PmsReturn;

/**
 * 退货 Service接口
 *
 * @author ruoyi
 */
public interface IPmsReturnService
{
    public List<PmsReturn> selectReturnList(PmsReturn pmsReturn);
    public PmsReturn selectReturnById(Long returnId);
    public int insertReturn(PmsReturn pmsReturn);
    public int updateReturn(PmsReturn pmsReturn);
    public int deleteReturnByIds(Long[] returnIds);

    /** 提交审批 */
    public int submitReturn(Long returnId);

    /** 审批退货（返回出库单号等信息） */
    public java.util.Map<String, Object> auditReturn(Long returnId, String status, String auditOpinion);

    /**
     * 查询存在进行中退货单的采购订单ID列表
     * 进行中 = 状态为草稿(0)、待审批(1)、已审批(2)、已驳回(5)
     * 用于前端过滤，避免同一订单同时存在多个进行中的退货单
     */
    public List<Long> selectInProgressReturnOrderIds();

    /**
     * 统计同一收货单下进行中的退货单数量（草稿/待审批/已审批/已驳回）
     * 用于收货单维度校验：一张收货单同一时间只允许一个进行中的退货单
     */
    public int countInProgressReturnByReceiveId(Long receiveId);

    /**
     * 采购退货一键出库（参考销售退货一键入库）：FEFO 扣减指定仓库库存，
     * 完成关联出库单（或补建），退货单转为已退货，并同步付款计划退货冲减
     *
     * @param returnId 退货单ID
     * @param warehouseId 出库仓库ID（为空时取关联收货单仓库）
     * @return 出库结果
     */
    public java.util.Map<String, Object> stockOutReturn(Long returnId, Long warehouseId);
}
