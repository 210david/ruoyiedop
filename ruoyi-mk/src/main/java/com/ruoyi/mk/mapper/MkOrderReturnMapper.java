package com.ruoyi.mk.mapper;

import java.math.BigDecimal;
import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.mk.domain.MkOrderReturn;
import com.ruoyi.mk.domain.MkOrderReturnItem;

/**
 * 订单退货 Mapper
 *
 * @author ruoyi
 */
public interface MkOrderReturnMapper
{
    List<MkOrderReturn> selectReturnList(MkOrderReturn orderReturn);
    MkOrderReturn selectReturnById(Long returnId);
    int insertReturn(MkOrderReturn orderReturn);
    int updateReturn(MkOrderReturn orderReturn);
    int deleteReturnByIds(Long[] returnIds);

    /** 作废退货单（仅草稿/待审批/已驳回/已通过未入库，状态置 9） */
    int markReturnVoid(@Param("returnId") Long returnId, @Param("operName") String operName);

    /** 统计订单下有效退货单数量（已通过/已退款/部分或已入库），用于冲红、作废、删除前拦截 */
    int countActiveReturnByOrderId(@Param("orderId") Long orderId);

    /** 统计订单下未完成退货单数量（已通过、部分退货入库） */
    int countUnfinishedReturnByOrderId(@Param("orderId") Long orderId);

    /** 统计订单下已完成退货单数量（已退款、已退货入库） */
    int countFinishedReturnByOrderId(@Param("orderId") Long orderId);

    /** 统计订单累计已退款金额 */
    BigDecimal selectRefundedAmountByOrderId(@Param("orderId") Long orderId);

    /** 统计订单某商品累计已退数量（已通过/已退款/部分或已入库） */
    BigDecimal selectReturnedQty(@Param("orderId") Long orderId, @Param("materialId") Long materialId);

    /** 退货明细 */
    List<MkOrderReturnItem> selectReturnItemsByReturnId(Long returnId);
    int insertReturnItem(MkOrderReturnItem item);
    int deleteReturnItemsByReturnId(Long returnId);
}
