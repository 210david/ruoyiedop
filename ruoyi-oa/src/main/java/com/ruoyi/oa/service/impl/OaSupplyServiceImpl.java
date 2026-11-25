package com.ruoyi.oa.service.impl;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DictUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.oa.domain.OaSupply;
import com.ruoyi.oa.mapper.OaSupplyMapper;
import com.ruoyi.oa.service.IOaSupplyService;

@Service
public class OaSupplyServiceImpl implements IOaSupplyService
{
    @Autowired
    private OaSupplyMapper oaSupplyMapper;

    @Override
    public OaSupply selectOaSupplyById(Long supplyId) { return oaSupplyMapper.selectOaSupplyById(supplyId); }

    @Override
    public List<OaSupply> selectOaSupplyList(OaSupply oaSupply) { return oaSupplyMapper.selectOaSupplyList(oaSupply); }

    @Override
    public int insertOaSupply(OaSupply oaSupply)
    {
        if (oaSupply.getTotalQty() == null) { oaSupply.setTotalQty(0); }
        if (oaSupply.getWarnQty() == null) { oaSupply.setWarnQty(0); }
        refreshStatus(oaSupply);
        return oaSupplyMapper.insertOaSupply(oaSupply);
    }

    @Override
    public int updateOaSupply(OaSupply oaSupply)
    {
        refreshStatus(oaSupply);
        return oaSupplyMapper.updateOaSupply(oaSupply);
    }

    @Override
    public int deleteOaSupplyByIds(Long[] supplyIds) { return oaSupplyMapper.deleteOaSupplyByIds(supplyIds); }

    @Override
    public AjaxResult importSupply(List<OaSupply> supplyList, boolean updateSupport, String operName)
    {
        if (StringUtils.isEmpty(supplyList))
        {
            throw new ServiceException("导入办公用品数据不能为空！");
        }
        int successNum = 0;
        int failureNum = 0;
        List<Map<String, Object>> successList = new ArrayList<>();
        List<Map<String, Object>> failureList = new ArrayList<>();
        for (OaSupply supply : supplyList)
        {
            try
            {
                if (StringUtils.isEmpty(supply.getSupplyName()))
                {
                    throw new ServiceException("用品名称不能为空");
                }
                if (supply.getTotalQty() == null) { supply.setTotalQty(0); }
                if (supply.getWarnQty() == null) { supply.setWarnQty(0); }
                if (supply.getTotalQty() < 0 || supply.getWarnQty() < 0)
                {
                    throw new ServiceException("库存数量与预警数量不能为负数");
                }
                if (StringUtils.isEmpty(supply.getStatus()))
                {
                    supply.setStatus("0");
                }
                else if (StringUtils.isEmpty(DictUtils.getDictLabel("oa_supply_status", supply.getStatus())))
                {
                    throw new ServiceException("用品状态【" + supply.getStatus() + "】不存在");
                }
                refreshStatus(supply);
                OaSupply exist = StringUtils.isNotEmpty(supply.getSupplyCode())
                        ? oaSupplyMapper.selectOaSupplyByCode(supply.getSupplyCode()) : null;
                if (exist != null)
                {
                    if (!updateSupport)
                    {
                        throw new ServiceException("用品编号【" + supply.getSupplyCode() + "】已存在");
                    }
                    supply.setSupplyId(exist.getSupplyId());
                    supply.setUpdateBy(operName);
                    oaSupplyMapper.updateOaSupply(supply);
                    successNum++;
                    successList.add(buildItem(supply.getSupplyName(), "更新成功"));
                }
                else
                {
                    supply.setCreateBy(operName);
                    oaSupplyMapper.insertOaSupply(supply);
                    successNum++;
                    successList.add(buildItem(supply.getSupplyName(), "新增成功"));
                }
            }
            catch (Exception e)
            {
                failureNum++;
                failureList.add(buildItem(supply.getSupplyName(), e.getMessage()));
            }
        }
        return importResult("办公用品台账", successNum, failureNum, successList, failureList);
    }

    /** 按库存数量与预警数量自动刷新状态（停用除外） */
    private void refreshStatus(OaSupply supply)
    {
        if ("2".equals(supply.getStatus())) { return; }
        if (supply.getTotalQty() != null && supply.getWarnQty() != null && supply.getTotalQty() <= supply.getWarnQty())
        {
            supply.setStatus("1");
        }
        else
        {
            supply.setStatus("0");
        }
    }

    private Map<String, Object> buildItem(String name, String msg)
    {
        java.util.Map<String, Object> item = new java.util.LinkedHashMap<>();
        item.put("supplyName", name);
        item.put("result", msg.contains("成功") ? msg : "导入失败");
        item.put("errorReason", msg.contains("成功") ? "" : msg);
        return item;
    }

    private AjaxResult importResult(String label, int successNum, int failureNum,
                                    List<Map<String, Object>> successList, List<Map<String, Object>> failureList)
    {
        Map<String, Object> data = new java.util.LinkedHashMap<>();
        data.put("successNum", successNum);
        data.put("failureNum", failureNum);
        data.put("successList", successList);
        data.put("failureList", failureList);
        String msg = label + "导入完成：成功 " + successNum + " 条，失败 " + failureNum + " 条";
        return AjaxResult.success(msg, data);
    }
}
