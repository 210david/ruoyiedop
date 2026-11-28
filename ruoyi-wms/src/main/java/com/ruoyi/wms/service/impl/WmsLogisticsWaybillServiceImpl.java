package com.ruoyi.wms.service.impl;

import com.ruoyi.common.annotation.DataScope;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.wms.domain.WmsLogisticsWaybill;
import com.ruoyi.wms.mapper.WmsLogisticsWaybillMapper;
import com.ruoyi.wms.service.IWmsLogisticsWaybillService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.system.utils.MessageHelper;

@Service
public class WmsLogisticsWaybillServiceImpl implements IWmsLogisticsWaybillService
{
    @Autowired
    private WmsLogisticsWaybillMapper waybillMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private MessageHelper messageHelper;

    @Override
    @DataScope(deptAlias = "wms_logistics_waybill")
    public List<WmsLogisticsWaybill> selectWaybillList(WmsLogisticsWaybill waybill)
    {
        return waybillMapper.selectWaybillList(waybill);
    }

    @Override
    public WmsLogisticsWaybill selectWaybillById(Long waybillId)
    {
        return waybillMapper.selectWaybillById(waybillId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertWaybill(WmsLogisticsWaybill waybill)
    {
        if (StringUtils.isEmpty(waybill.getWaybillNo()))
        {
            waybill.setWaybillNo(mkNumberRuleService.generateNumber("wms_logistics"));
        }
        waybill.setDelFlag("0");
        waybill.setCreateBy(SecurityUtils.getUsername());
        waybill.setCreateTime(new Date());
        if (waybill.getStatus() == null)
        {
            waybill.setStatus("0");
        }
        return waybillMapper.insertWaybill(waybill);
    }

    @Override
    public int updateWaybill(WmsLogisticsWaybill waybill)
    {
        WmsLogisticsWaybill old = waybillMapper.selectWaybillById(waybill.getWaybillId());
        if (old == null)
        {
            throw new ServiceException("运单不存在");
        }
        if (!"0".equals(old.getStatus()))
        {
            throw new ServiceException("只有待发货状态的运单可以修改");
        }
        waybill.setUpdateBy(SecurityUtils.getUsername());
        return waybillMapper.updateWaybill(waybill);
    }

    @Override
    public int deleteWaybillByIds(Long[] waybillIds)
    {
        for (Long waybillId : waybillIds)
        {
            WmsLogisticsWaybill old = waybillMapper.selectWaybillById(waybillId);
            if (old != null)
            {
                if ("1".equals(old.getStatus()))
                {
                    throw new ServiceException("运单" + old.getWaybillNo() + "运输中，无法删除；请先作废");
                }
                if ("2".equals(old.getStatus()))
                {
                    throw new ServiceException("运单" + old.getWaybillNo() + "已签收，无法删除");
                }
            }
        }
        int rows = waybillMapper.deleteWaybillByIds(waybillIds);
        // 运单删除后同步关闭关联消息提醒，避免消息中心残留"孤儿消息"
        for (Long waybillId : waybillIds)
        {
            messageHelper.markHandled("wms", waybillId);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int shipWaybill(Long waybillId)
    {
        WmsLogisticsWaybill waybill = waybillMapper.selectWaybillById(waybillId);
        if (waybill == null || !"0".equals(waybill.getStatus()))
        {
            throw new ServiceException("运单状态不正确，只有待发货的运单可以发货");
        }
        waybill.setStatus("1");
        waybill.setShipDate(new Date());
        waybill.setUpdateBy(SecurityUtils.getUsername());
        int rows = waybillMapper.updateWaybill(waybill);
        // 发送消息：运单已发货，请关注签收
        messageHelper.sendMessage(
            "运单" + waybill.getWaybillNo() + "已发货",
            "承运商：" + (waybill.getCarrierName() != null ? waybill.getCarrierName() : "") + "，收货人：" + (waybill.getReceiverName() != null ? waybill.getReceiverName() : "") + "，请关注物流跟踪并确认签收",
            "1", "1", "wms", waybillId,
            "/wms/logistics/waybill?id=" + waybillId,
            "wms:logistics:edit",
            null,
            "物流管理"
        );
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int signWaybill(Long waybillId)
    {
        WmsLogisticsWaybill waybill = waybillMapper.selectWaybillById(waybillId);
        if (waybill == null || !"1".equals(waybill.getStatus()))
        {
            throw new ServiceException("运单状态不正确，只有运输中的运单可以签收");
        }
        waybill.setStatus("2");
        waybill.setSignDate(new Date());
        waybill.setUpdateBy(SecurityUtils.getUsername());
        int rows = waybillMapper.updateWaybill(waybill);
        // 签收后标记"已发货"消息为已处理
        messageHelper.markHandled("wms", waybillId);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int voidWaybill(Long waybillId)
    {
        WmsLogisticsWaybill waybill = waybillMapper.selectWaybillById(waybillId);
        if (waybill == null)
        {
            throw new ServiceException("运单不存在");
        }
        // 只有待发货(0)和运输中(1)状态可以作废，已签收(2)不可作废
        if (!"0".equals(waybill.getStatus()) && !"1".equals(waybill.getStatus()))
        {
            throw new ServiceException("当前状态无法作废，只有待发货或运输中的运单可以作废");
        }
        waybill.setStatus("3");
        waybill.setUpdateBy(SecurityUtils.getUsername());
        int rows = waybillMapper.updateWaybill(waybill);
        // 运单已作废，标记之前的消息为已处理
        messageHelper.markHandled("wms", waybillId);
        return rows;
    }
}
