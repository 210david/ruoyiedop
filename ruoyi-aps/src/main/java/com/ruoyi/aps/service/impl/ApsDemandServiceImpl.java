package com.ruoyi.aps.service.impl;

import java.math.BigDecimal;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.annotation.DataScope;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.aps.domain.ApsDemand;
import com.ruoyi.aps.mapper.ApsDemandMapper;
import com.ruoyi.aps.service.IApsDemandService;
import com.ruoyi.mk.domain.MkOrder;
import com.ruoyi.mk.domain.MkOrderItem;
import com.ruoyi.mk.mapper.MkOrderMapper;
import com.ruoyi.mk.service.IMkNumberRuleService;

/**
 * 待排产需求 Service 实现
 *
 * 同步口径：营销「已发货(2)/已完成(4)」及之后仍可生产的审核通过订单明细；
 * 以 order_item_id 幂等去重，已存在明细行不再重复生成。
 *
 * @author ruoyi
 */
@Service
public class ApsDemandServiceImpl implements IApsDemandService
{
    /** 参与排产的订单状态白名单（已发货/已完成） */
    private static final List<String> SYNC_ORDER_STATUS = java.util.Arrays.asList("2", "4");

    @Autowired
    private ApsDemandMapper demandMapper;

    @Autowired
    private MkOrderMapper mkOrderMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    @DataScope(deptAlias = "aps_demand")
    public List<ApsDemand> selectDemandList(ApsDemand demand)
    {
        return demandMapper.selectDemandList(demand);
    }

    @Override
    public ApsDemand selectDemandById(Long demandId)
    {
        return demandMapper.selectDemandById(demandId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public String syncFromSaleOrders()
    {
        MkOrder query = new MkOrder();
        int created = 0;
        int skipped = 0;
        for (String status : SYNC_ORDER_STATUS)
        {
            query.setOrderStatus(status);
            List<MkOrder> orders = mkOrderMapper.selectOrderList(query);
            if (orders == null)
            {
                continue;
            }
            for (MkOrder order : orders)
            {
                List<MkOrderItem> items = mkOrderMapper.selectOrderItems(order.getOrderId());
                if (items == null)
                {
                    continue;
                }
                for (MkOrderItem item : items)
                {
                    if (item.getQuantity() == null || item.getQuantity().compareTo(BigDecimal.ZERO) <= 0)
                    {
                        continue;
                    }
                    // 幂等检查以 order_item_id 为准
                    ApsDemand check = new ApsDemand();
                    check.setOrderItemId(item.getItemId());
                    List<ApsDemand> dup = demandMapper.selectDemandList(check);
                    if (dup != null && !dup.isEmpty())
                    {
                        skipped++;
                        continue;
                    }
                    ApsDemand demand = new ApsDemand();
                    demand.setDemandNo(mkNumberRuleService.generateNumber("aps_demand"));
                    demand.setOrderId(order.getOrderId());
                    demand.setOrderNo(order.getOrderNo());
                    demand.setOrderItemId(item.getItemId());
                    demand.setLineNo(item.getLineNo());
                    demand.setCustomerName(order.getCustomerName());
                    demand.setProductId(item.getMaterialId());
                    demand.setProductCode(item.getMaterialCode());
                    demand.setProductName(item.getProductName());
                    demand.setSpecModel(item.getProductSpec());
                    demand.setUnit(item.getUnit());
                    demand.setDemandQty(item.getQuantity());
                    demand.setPlanedQty(BigDecimal.ZERO);
                    demand.setDemandDate(order.getDeliverTime());
                    demand.setIsExport(StringUtils.isNotEmpty(order.getRemark()) && order.getRemark().contains("出口") ? "1" : "0");
                    demand.setDemandStatus("0");
                    demand.setCreateBy(SecurityUtils.getUsername());
                    demand.setRemark("销售订单同步");
                    demandMapper.insertDemand(demand);
                    created++;
                }
            }
        }
        return "同步完成：新增 " + created + " 条待排产需求，跳过已同步明细 " + skipped + " 条";
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertDemand(ApsDemand demand)
    {
        if (StringUtils.isEmpty(demand.getProductName()))
        {
            throw new ServiceException("请填写产品名称");
        }
        demand.setDemandNo(mkNumberRuleService.generateNumber("aps_demand"));
        demand.setDemandStatus("0");
        if (demand.getPlanedQty() == null)
        {
            demand.setPlanedQty(BigDecimal.ZERO);
        }
        demand.setCreateBy(SecurityUtils.getUsername());
        demand.setCreateTime(DateUtils.getNowDate());
        return demandMapper.insertDemand(demand);
    }

    @Override
    public int updateDemand(ApsDemand demand)
    {
        demand.setUpdateBy(SecurityUtils.getUsername());
        return demandMapper.updateDemand(demand);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteDemandByIds(Long[] demandIds)
    {
        for (Long demandId : demandIds)
        {
            ApsDemand exist = demandMapper.selectDemandById(demandId);
            if (exist != null && "1".equals(exist.getDemandStatus()))
            {
                throw new ServiceException("需求【" + exist.getDemandNo() + "】已转计划，不允许删除");
            }
        }
        return demandMapper.deleteDemandByIds(demandIds);
    }
}
