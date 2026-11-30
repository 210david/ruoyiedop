package com.ruoyi.wms.service.impl;

import com.ruoyi.common.annotation.DataScope;
import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.wms.domain.WmsInventory;
import com.ruoyi.wms.domain.WmsMoveOrder;
import com.ruoyi.wms.domain.WmsWarehouse;
import com.ruoyi.wms.mapper.WmsInventoryMapper;
import com.ruoyi.wms.mapper.WmsMoveOrderMapper;
import com.ruoyi.wms.mapper.WmsWarehouseMapper;
import com.ruoyi.wms.service.IWmsMoveOrderService;
import com.ruoyi.wms.service.IWmsInventoryService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.system.utils.MessageHelper;

@Service
public class WmsMoveOrderServiceImpl implements IWmsMoveOrderService
{
    @Autowired
    private WmsMoveOrderMapper wmsMoveOrderMapper;

    @Autowired
    private IWmsInventoryService wmsInventoryService;

    @Autowired
    private WmsInventoryMapper wmsInventoryMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private MessageHelper messageHelper;

    @Autowired
    private WmsWarehouseMapper wmsWarehouseMapper;

    @Override
    @DataScope(deptAlias = "wms_move_order")
    public List<WmsMoveOrder> selectMoveOrderList(WmsMoveOrder move)
    {
        return wmsMoveOrderMapper.selectMoveOrderList(move);
    }

    @Override
    public WmsMoveOrder selectMoveOrderById(Long moveId)
    {
        return wmsMoveOrderMapper.selectMoveOrderById(moveId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertMoveOrder(WmsMoveOrder move)
    {
        Long fromWarehouseId = move.getFromWarehouseId() != null ? move.getFromWarehouseId() : move.getWarehouseId();
        Long toWarehouseId = move.getToWarehouseId() != null ? move.getToWarehouseId() : fromWarehouseId;
        if (fromWarehouseId == null)
        {
            throw new ServiceException("请选择源仓库");
        }
        if (toWarehouseId == null)
        {
            throw new ServiceException("请选择目标仓库");
        }
        if (move.getMaterialId() == null)
        {
            throw new ServiceException("请选择调拨物料");
        }
        WmsWarehouse fromWarehouse = requireWarehouse(fromWarehouseId, "源仓库");
        WmsWarehouse toWarehouse = requireWarehouse(toWarehouseId, "目标仓库");
        Long fromLocationId = resolveTransferLocation(fromWarehouse, move.getFromLocationId(), "源库位");
        Long toLocationId = resolveTransferLocation(toWarehouse, move.getToLocationId(), "目标库位");
        if (fromWarehouseId.equals(toWarehouseId) && fromLocationId.equals(toLocationId))
        {
            throw new ServiceException("源与目标相同，无需移库/调拨");
        }
        // 校验调拨数量
        if (move.getMoveQty() == null || move.getMoveQty().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("移库数量必须大于0");
        }
        move.setBatchNo(move.getBatchNo() == null ? "" : move.getBatchNo());
        // 校验源仓库/库位库存是否充足
        WmsInventory queryInv = new WmsInventory();
        queryInv.setWarehouseId(fromWarehouseId);
        queryInv.setMaterialId(move.getMaterialId());
        queryInv.setLocationId(fromLocationId);
        if (StringUtils.isNotEmpty(move.getBatchNo()))
        {
            queryInv.setBatchNo(move.getBatchNo());
        }
        List<WmsInventory> invList = wmsInventoryMapper.selectInventoryList(queryInv);
        if (invList == null || invList.isEmpty())
        {
            throw new ServiceException("源仓库/库位不存在该物料库存");
        }
        WmsInventory inv = invList.get(0);
        if (inv.getQty().compareTo(move.getMoveQty()) < 0)
        {
            throw new ServiceException("源仓库/库位库存不足，可用数量：" + inv.getQty() + "，移库数量：" + move.getMoveQty());
        }
        if (StringUtils.isEmpty(move.getMoveNo()))
        {
            move.setMoveNo(mkNumberRuleService.generateNumber("wms_move"));
        }
        move.setWarehouseId(fromWarehouseId);
        move.setFromWarehouseId(fromWarehouseId);
        move.setToWarehouseId(toWarehouseId);
        move.setFromWarehouseName(fromWarehouse.getWarehouseName());
        move.setToWarehouseName(toWarehouse.getWarehouseName());
        move.setWarehouseName(fromWarehouse.getWarehouseName());
        move.setFromLocationId(fromLocationId);
        move.setToLocationId(toLocationId);
        move.setDelFlag("0");
        move.setCreateBy(SecurityUtils.getUsername());
        move.setCreateTime(new Date());
        if (move.getStatus() == null)
        {
            move.setStatus("0");
        }
        int rows = wmsMoveOrderMapper.insertMoveOrder(move);
        // 发送消息：移库/调拨单待审批
        messageHelper.sendMessage(
            "移库单" + move.getMoveNo() + "待审批",
            "物料：" + (move.getMaterialName() != null ? move.getMaterialName() : "")
                    + "，源仓库：" + transferWarehouseText(fromWarehouse, fromLocationId)
                    + " → 目标仓库：" + transferWarehouseText(toWarehouse, toLocationId)
                    + "，数量：" + move.getMoveQty(),
            "3", "2", "wms", move.getMoveId(),
            "/wms/move?id=" + move.getMoveId(),
            "wms:move:edit",
"0",  // bizStatus: 待审批
            "移库管理"  // bizEntryName
);
        return rows;
    }

    /** 校验并返回仓库（必须是仓库级节点） */
    private WmsWarehouse requireWarehouse(Long warehouseId, String label)
    {
        WmsWarehouse warehouse = wmsWarehouseMapper.selectWarehouseById(warehouseId);
        if (warehouse == null || !"1".equals(warehouse.getNodeType()))
        {
            throw new ServiceException(label + "不存在");
        }
        return warehouse;
    }

    /**
     * 解析调拨库位：仓库未启用库位管理返回 0（默认库位）；
     * 启用库位管理时必须选择属于该仓库的仓位。
     */
    private Long resolveTransferLocation(WmsWarehouse warehouse, Long locationId, String label)
    {
        boolean locationMode = warehouse.getEnableLocation() != null && warehouse.getEnableLocation() == 1;
        if (!locationMode)
        {
            return 0L;
        }
        if (wmsWarehouseMapper.countLocationsByWarehouseId(warehouse.getWarehouseId()) == 0)
        {
            throw new ServiceException("仓库【" + warehouse.getWarehouseName() + "】已启用库位管理但尚未配置仓位，请先在仓库管理中新增仓位");
        }
        if (locationId == null)
        {
            throw new ServiceException("请选择" + label);
        }
        WmsWarehouse location = wmsWarehouseMapper.selectWarehouseById(locationId);
        if (location == null || !"3".equals(location.getNodeType()))
        {
            throw new ServiceException(label + "不存在或不是仓位节点");
        }
        String ancestors = location.getAncestors();
        boolean belongs = false;
        if (StringUtils.isNotEmpty(ancestors))
        {
            for (String id : ancestors.split(","))
            {
                if (warehouse.getWarehouseId().toString().equals(id.trim()))
                {
                    belongs = true;
                    break;
                }
            }
        }
        if (!belongs)
        {
            throw new ServiceException(label + "不属于仓库【" + warehouse.getWarehouseName() + "】");
        }
        return locationId;
    }

    /** 调拨仓库描述：仓库（默认库位）或 仓库 / 库位 */
    private String transferWarehouseText(WmsWarehouse warehouse, Long locationId)
    {
        if (locationId == null || locationId == 0L)
        {
            return warehouse.getWarehouseName() + "（默认库位）";
        }
        WmsWarehouse location = wmsWarehouseMapper.selectWarehouseById(locationId);
        return warehouse.getWarehouseName() + " / " + (location != null ? location.getWarehouseName() : locationId);
    }

    @Override
    public int updateMoveOrder(WmsMoveOrder move)
    {
        return wmsMoveOrderMapper.updateMoveOrder(move);
    }

    @Override
    public int deleteMoveOrderByIds(Long[] moveIds)
    {
        int rows = wmsMoveOrderMapper.deleteMoveOrderByIds(moveIds);
        // 移库单删除后同步关闭关联消息提醒，避免消息中心残留"孤儿消息"
        for (Long moveId : moveIds)
        {
            messageHelper.markHandled("wms", moveId);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int approveMove(Long moveId, String approveOpinion)
    {
        WmsMoveOrder move = wmsMoveOrderMapper.selectMoveOrderById(moveId);
        if (move == null || !"0".equals(move.getStatus()))
        {
            throw new ServiceException("移库单状态不正确，无法审批");
        }
        move.setStatus("1");
        move.setApproveBy(SecurityUtils.getUsername());
        move.setApproveTime(new Date());
        move.setApproveOpinion(approveOpinion);
        int rows = wmsMoveOrderMapper.updateMoveOrder(move);
        // 发送消息：移库单已审批通过
        messageHelper.sendMessage(
            "移库单" + move.getMoveNo() + "已审批通过，请执行移库",
            "物料：" + (move.getMaterialName() != null ? move.getMaterialName() : "")
                    + "，源仓库：" + (move.getFromWarehouseName() != null ? move.getFromWarehouseName() : "")
                    + (move.getFromLocationName() != null ? " / " + move.getFromLocationName() : "（默认库位）")
                    + " → 目标仓库：" + (move.getToWarehouseName() != null ? move.getToWarehouseName() : "")
                    + (move.getToLocationName() != null ? " / " + move.getToLocationName() : "（默认库位）")
                    + "，数量：" + move.getMoveQty(),
            "1", "1", "wms", moveId,
            "/wms/move?id=" + moveId,
            "wms:move:edit",
            null,
            "移库管理"  // bizEntryName
        );
        // 移库审批通过，标记"待审批"消息为已处理
        messageHelper.markHandled("wms", moveId);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int rejectMove(Long moveId, String approveOpinion)
    {
        WmsMoveOrder move = wmsMoveOrderMapper.selectMoveOrderById(moveId);
        if (move == null || !"0".equals(move.getStatus()))
        {
            throw new ServiceException("移库单状态不正确，无法驳回");
        }
        move.setStatus("4");
        move.setApproveBy(SecurityUtils.getUsername());
        move.setApproveTime(new Date());
        move.setApproveOpinion(approveOpinion);
        int rows = wmsMoveOrderMapper.updateMoveOrder(move);
        // 发送消息：移库单已被驳回
        messageHelper.sendMessage(
            "移库单" + move.getMoveNo() + "审批被驳回",
            "驳回原因：" + (approveOpinion != null ? approveOpinion : "无"),
            "1", "2", "wms", moveId,
            "/wms/move?id=" + moveId,
            "wms:move:edit",
            null,
            "移库管理"  // bizEntryName
        );
        // 移库审批被驳回，标记"待审批"消息为已处理
        messageHelper.markHandled("wms", moveId);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int executeMove(Long moveId)
    {
        WmsMoveOrder move = wmsMoveOrderMapper.selectMoveOrderById(moveId);
        if (move == null || !"1".equals(move.getStatus()))
        {
            throw new ServiceException("移库单状态不正确，无法执行");
        }
        Long fromWarehouseId = move.getFromWarehouseId() != null ? move.getFromWarehouseId() : move.getWarehouseId();
        Long toWarehouseId = move.getToWarehouseId() != null ? move.getToWarehouseId() : fromWarehouseId;
        Long fromLocationId = move.getFromLocationId() == null ? 0L : move.getFromLocationId();
        Long toLocationId = move.getToLocationId() == null ? 0L : move.getToLocationId();
        if (fromWarehouseId.equals(toWarehouseId) && fromLocationId.equals(toLocationId))
        {
            throw new ServiceException("源与目标相同，无需移库/调拨");
        }
        String username = SecurityUtils.getUsername();
        // 移库/调拨属于库存位置调整，不适用负库存政策：执行前再校验一次源库位实际可用量，避免移出负库存
        validateSourceInventoryEnough(move, fromWarehouseId, fromLocationId);
        // 源仓库扣减
        wmsInventoryService.reduceInventory(move.getMaterialId(), fromWarehouseId,
                fromLocationId, move.getBatchNo(), move.getMoveQty(), "3", "move_out", move.getMoveNo(), username);
        // 目标仓库增加
        wmsInventoryService.addInventory(move.getMaterialId(), toWarehouseId,
                toLocationId, move.getBatchNo(), move.getMoveQty(), "2", "move_in", move.getMoveNo(), username, null, null);
        // update status
        move.setStatus("2");
        move.setCompleteTime(new Date());
        return wmsMoveOrderMapper.updateMoveOrder(move);
    }

    /**
     * 移库执行前严格校验源库位库存（移库/调拨不适用负库存政策，避免凭空产生库存）
     */
    private void validateSourceInventoryEnough(WmsMoveOrder move, Long fromWarehouseId, Long fromLocationId)
    {
        WmsInventory query = new WmsInventory();
        query.setMaterialId(move.getMaterialId());
        query.setWarehouseId(fromWarehouseId);
        query.setLocationId(fromLocationId);
        List<WmsInventory> list = wmsInventoryService.selectInventoryList(query);
        String sourceBatch = move.getBatchNo() == null ? "" : move.getBatchNo();
        BigDecimal available = BigDecimal.ZERO;
        if (list != null)
        {
            for (WmsInventory inv : list)
            {
                String batch = inv.getBatchNo() == null ? "" : inv.getBatchNo();
                if (!sourceBatch.equals(batch))
                {
                    continue;
                }
                BigDecimal qty = inv.getQty() == null ? BigDecimal.ZERO : inv.getQty();
                BigDecimal lockQty = inv.getLockQty() == null ? BigDecimal.ZERO : inv.getLockQty();
                available = available.add(qty.subtract(lockQty));
            }
        }
        if (available.compareTo(move.getMoveQty()) < 0)
        {
            throw new ServiceException("源库位库存不足（可用 " + available + "，移库数量 " + move.getMoveQty() + "），移库/调拨不支持负库存");
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int voidMove(Long moveId)
    {
        WmsMoveOrder move = wmsMoveOrderMapper.selectMoveOrderById(moveId);
        if (move == null)
        {
            throw new ServiceException("移库单不存在");
        }
        // 只有待审批(0)和已批准(1)状态可以作废，已完成(2)不可作废
        if (!"0".equals(move.getStatus()) && !"1".equals(move.getStatus()))
        {
            throw new ServiceException("当前状态无法作废，只有待审批或已批准的移库单可以作废");
        }
        move.setStatus("3");
        int rows = wmsMoveOrderMapper.updateMoveOrder(move);
        // 发送消息：移库单已作废
        messageHelper.sendMessage(
            "移库单" + move.getMoveNo() + "已作废",
            "",
            "1", "2", "wms", moveId,
            "/wms/move?id=" + moveId,
            "wms:move:edit",
            null,
            "移库管理"  // bizEntryName
        );
        // 移库已作废，标记之前的消息为已处理
        messageHelper.markHandled("wms", moveId);
        return rows;
    }

}
