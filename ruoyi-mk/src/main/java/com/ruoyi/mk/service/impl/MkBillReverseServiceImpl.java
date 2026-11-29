package com.ruoyi.mk.service.impl;

import java.math.BigDecimal;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.billing.BillReverseRequest;
import com.ruoyi.mk.mapper.MkBillReverseMapper;
import com.ruoyi.mk.mapper.MkPaymentPlanMapper;
import com.ruoyi.mk.service.IMkBillReverseService;
import com.ruoyi.mk.service.IMkNumberRuleService;

/**
 * 单据冲红 Service 实现
 * 原理：原单保留不动，生成镜像负数单（数量金额取负），库存与往来自动对冲。
 * 适用：销售开单（已出库）/销售退货（已入库）/销售换货（双向）/进货开单（已入库）。
 * 冲红不触发价格回写；已冲红原单不可再次冲红；冲红原因必填。
 *
 * @author ruoyi
 */
@Service
public class MkBillReverseServiceImpl implements IMkBillReverseService
{
    @Autowired
    private MkBillReverseMapper reverseMapper;

    @Autowired
    private MkPaymentPlanMapper mkPaymentPlanMapper;

    @Autowired
    private IMkNumberRuleService numberRuleService;

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> reverse(BillReverseRequest request)
    {
        String operName = SecurityUtils.getUsername();
        if (StringUtils.isEmpty(request.getBizType()) || StringUtils.isEmpty(request.getOrigNo()))
        {
            throw new ServiceException("业务类型与原单号不能为空");
        }
        if (StringUtils.isEmpty(request.getReverseReason()))
        {
            throw new ServiceException("冲红原因必填（开错数量/开错价格/客户取消等）");
        }
        if (reverseMapper.countReversed(request.getBizType(), request.getOrigNo()) > 0)
        {
            throw new ServiceException("该单据已冲红，不允许重复冲红");
        }
        Map<String, Object> orig = reverseMapper.selectOrigBill(request.getBizType(), request.getOrigNo());
        if (orig == null)
        {
            throw new ServiceException("原单不存在：" + request.getOrigNo());
        }
        String reverseNo = numberRuleService.generateNumber("mk_red_reverse");
        BigDecimal amount;

        switch (request.getBizType())
        {
            case "sale_billing":
                amount = reverseSaleBilling(orig, reverseNo, request.getReverseReason(), operName);
                break;
            case "sale_return":
                amount = reverseSaleReturn(orig, reverseNo, operName);
                break;
            case "sale_exchange":
                amount = reverseSaleExchange(orig, reverseNo, operName);
                break;
            case "purchase_billing":
                amount = reversePurchase(orig, reverseNo, operName);
                break;
            default:
                throw new ServiceException("不支持的业务类型：" + request.getBizType());
        }

        reverseMapper.insertReverse(reverseNo, request.getBizType(), request.getOrigNo(), amount, request.getReverseReason(), operName);
        reverseMapper.markOrigReversed(request.getBizType(), request.getOrigNo());

        // 换货冲红后重算订单换货差额，冲红的差额不再计入应收
        if ("sale_exchange".equals(request.getBizType()))
        {
            Long orderId = reverseMapper.selectExchangeOrderIdByNo(request.getOrigNo());
            if (orderId != null)
            {
                mkPaymentPlanMapper.syncExchangeDiffByOrderId(orderId);
                mkPaymentPlanMapper.refreshPaymentStatusByOrderId(orderId);
            }
        }

        Map<String, Object> r = new HashMap<>();
        r.put("reverseNo", reverseNo);
        r.put("origNo", request.getOrigNo());
        r.put("amount", amount);
        r.put("message", "冲红成功：原单已保留，冲红单【" + reverseNo + "】已生成并完成库存往来对冲");
        return r;
    }

    /** 销货冲红：镜像负数出库单 + 库存回补 */
    private BigDecimal reverseSaleBilling(Map<String, Object> orig, String reverseNo, String reason, String operName)
    {
        Long warehouseId = Long.valueOf(String.valueOf(orig.get("warehouseId")));
        BigDecimal totalQty = orig.get("totalQty") != null ? new BigDecimal(String.valueOf(orig.get("totalQty"))) : BigDecimal.ZERO;
        reverseMapper.insertOutboundReverse(String.valueOf(orig.get("origNo")), warehouseId, totalQty,
                "【红字反冲】原单号：" + orig.get("origNo") + "；原因：" + reason, operName);
        String outboundNo = String.valueOf(orig.get("origNo")) + "-R";
        Long outboundId = reverseMapper.selectOutboundIdByNo(outboundNo);
        List<Map<String, Object>> details = reverseMapper.selectOutboundDetails(String.valueOf(orig.get("origNo")));
        for (Map<String, Object> d : details)
        {
            Long materialId = Long.valueOf(String.valueOf(d.get("materialId")));
            BigDecimal qty = new BigDecimal(String.valueOf(d.get("qty")));
            String batchNo = d.get("batchNo") != null ? String.valueOf(d.get("batchNo")) : "";
            int updated = reverseMapper.reverseStock(materialId, warehouseId, batchNo, qty, operName);
            if (updated < 1)
            {
                reverseMapper.reverseStockInsert(materialId, warehouseId, batchNo, qty, operName);
            }
            reverseMapper.insertOutboundReverseDetail(outboundId, materialId,
                    String.valueOf(d.get("materialCode")), String.valueOf(d.get("materialName")),
                    d.get("specModel") != null ? String.valueOf(d.get("specModel")) : null,
                    d.get("unit") != null ? String.valueOf(d.get("unit")) : null, batchNo, qty);
            reverseMapper.insertInventoryLog(materialId, warehouseId, batchNo, qty, reverseNo, operName, "reverse_in", "销货冲红库存回补");
        }
        return totalQty;
    }

    /** 退货冲红：退回的货再扣回去 */
    private BigDecimal reverseSaleReturn(Map<String, Object> orig, String reverseNo, String operName)
    {
        Long warehouseId = Long.valueOf(String.valueOf(orig.get("warehouseId")));
        List<Map<String, Object>> items = reverseMapper.selectReturnItems(String.valueOf(orig.get("origNo")));
        for (Map<String, Object> it : items)
        {
            if (!"1".equals(String.valueOf(it.get("isFee"))))
            {
                Long materialId = Long.valueOf(String.valueOf(it.get("materialId")));
                BigDecimal qty = new BigDecimal(String.valueOf(it.get("quantity")));
                int updated = reverseMapper.reverseStock(materialId, warehouseId, "", qty.negate(), operName);
                if (updated < 1)
                {
                    reverseMapper.reverseStockInsert(materialId, warehouseId, "", qty.negate(), operName);
                }
                reverseMapper.insertInventoryLog(materialId, warehouseId, "", qty.negate(), reverseNo, operName, "reverse_out", "退货冲红库存回退");
            }
        }
        createInboundReverseDocs("销售退货入库，关联退货单：" + String.valueOf(orig.get("origNo")), reverseNo, operName);
        return orig.get("amount") != null ? new BigDecimal(String.valueOf(orig.get("amount"))) : BigDecimal.ZERO;
    }

    /** 换货冲红：换回退回、换发回补 */
    private BigDecimal reverseSaleExchange(Map<String, Object> orig, String reverseNo, String operName)
    {
        Long outWh = Long.valueOf(String.valueOf(orig.get("outWarehouseId")));
        Long inWh = Long.valueOf(String.valueOf(orig.get("inWarehouseId")));
        List<Map<String, Object>> items = reverseMapper.selectExchangeItems(String.valueOf(orig.get("origNo")));
        for (Map<String, Object> it : items)
        {
            Long materialId = Long.valueOf(String.valueOf(it.get("materialId")));
            BigDecimal qty = new BigDecimal(String.valueOf(it.get("quantity")));
            if ("0".equals(String.valueOf(it.get("direction"))))
            {
                // 换回冲红 = 从换回仓扣回（原为退回入库）
                int updated = reverseMapper.reverseStock(materialId, outWh, "", qty.negate(), operName);
                if (updated < 1) { reverseMapper.reverseStockInsert(materialId, outWh, "", qty.negate(), operName); }
                reverseMapper.insertInventoryLog(materialId, outWh, "", qty.negate(), reverseNo, operName, "reverse_out", "换货冲红换回退回");
            }
            else
            {
                // 换发冲红 = 加回换发仓（原为发给客户出库）
                int updated = reverseMapper.reverseStock(materialId, inWh, "", qty, operName);
                if (updated < 1) { reverseMapper.reverseStockInsert(materialId, inWh, "", qty, operName); }
                reverseMapper.insertInventoryLog(materialId, inWh, "", qty, reverseNo, operName, "reverse_in", "换货冲红换发回补");
            }
        }
        String exchangeNo = String.valueOf(orig.get("origNo"));
        createInboundReverseDocs("销售换货换回入库，关联换货单：" + exchangeNo, reverseNo, operName);
        createOutboundReverseDocs("销售换货换发出库，关联换货单：" + exchangeNo, reverseNo, operName);
        return orig.get("amount") != null ? new BigDecimal(String.valueOf(orig.get("amount"))) : BigDecimal.ZERO;
    }

    /** 进货冲红：入库回退 + 应付冲减 */
    private BigDecimal reversePurchase(Map<String, Object> orig, String reverseNo, String operName)
    {
        Long warehouseId = Long.valueOf(String.valueOf(orig.get("warehouseId")));
        List<Map<String, Object>> items = reverseMapper.selectPurchaseItems(String.valueOf(orig.get("origNo")));
        for (Map<String, Object> it : items)
        {
            Long materialId = Long.valueOf(String.valueOf(it.get("materialId")));
            BigDecimal qty = new BigDecimal(String.valueOf(it.get("quantity")));
            int updated = reverseMapper.reverseStock(materialId, warehouseId, "", qty.negate(), operName);
            if (updated < 1)
            {
                reverseMapper.reverseStockInsert(materialId, warehouseId, "", qty.negate(), operName);
            }
            reverseMapper.insertInventoryLog(materialId, warehouseId, "", qty.negate(), reverseNo, operName, "reverse_out", "进货冲红入库回退");
        }
        createInboundReverseDocs("进货开单入库，关联进货单：" + String.valueOf(orig.get("origNo")), reverseNo, operName);
        BigDecimal total = orig.get("amount") != null ? new BigDecimal(String.valueOf(orig.get("amount"))) : BigDecimal.ZERO;
        if (orig.get("supplierId") != null)
        {
            Long supplierId = Long.valueOf(String.valueOf(orig.get("supplierId")));
            reverseMapper.insertApNegative(supplierId, "purchase_reverse", String.valueOf(orig.get("origNo")), total.negate(), "进货冲红应付冲减", operName);
        }
        return total;
    }

    /** 冲红联动：按原入库单生成红字入库单（负数镜像），并标记原单已冲红 */
    private void createInboundReverseDocs(String remarkPrefix, String reverseNo, String operName)
    {
        for (Map<String, Object> orig : reverseMapper.selectInboundOrdersByRemark(remarkPrefix))
        {
            String origNo = String.valueOf(orig.get("orderNo"));
            String redNo = origNo + "-R";
            reverseMapper.insertInboundReverse(origNo, operName,
                    "【红字反冲】原单号：" + origNo + "；冲红单：" + reverseNo);
            Long redId = reverseMapper.selectInboundIdByNo(redNo);
            if (redId != null)
            {
                reverseMapper.insertInboundReverseDetails(
                        Long.valueOf(String.valueOf(orig.get("orderId"))), redId, operName);
            }
            reverseMapper.markInboundReversed(origNo);
        }
    }

    /** 冲红联动：按原出库单生成红字出库单（负数镜像），并标记原单已冲红 */
    private void createOutboundReverseDocs(String remarkPrefix, String reverseNo, String operName)
    {
        for (Map<String, Object> orig : reverseMapper.selectOutboundOrdersByRemark(remarkPrefix))
        {
            String origNo = String.valueOf(orig.get("orderNo"));
            String redNo = origNo + "-R";
            reverseMapper.insertOutboundReverseByOrder(origNo, operName,
                    "【红字反冲】原单号：" + origNo + "；冲红单：" + reverseNo);
            Long redId = reverseMapper.selectOutboundIdByNo(redNo);
            if (redId != null)
            {
                reverseMapper.insertOutboundReverseDetailsByOrder(
                        Long.valueOf(String.valueOf(orig.get("orderId"))), redId, operName);
            }
            reverseMapper.markOutboundReversed(origNo);
        }
    }
}
