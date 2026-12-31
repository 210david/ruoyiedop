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
import com.ruoyi.aps.domain.ApsWoMaterial;
import com.ruoyi.aps.domain.ApsWorkOrder;
import com.ruoyi.aps.mapper.ApsWoMaterialMapper;
import com.ruoyi.aps.service.IApsWoMaterialService;
import com.ruoyi.system.utils.MessageHelper;

/**
 * APS工单物料需求 Service 实现
 *
 * 生成：工单下发自动展开（单耗1，产品自身）→ 仓储领料待办；
 * 回写：领料累计 → 状态刷新；缺口 → 预警+采购线索待办。
 *
 * @author ruoyi
 */
@Service
public class ApsWoMaterialServiceImpl implements IApsWoMaterialService
{
    @Autowired
    private ApsWoMaterialMapper materialMapper;

    @Autowired
    private MessageHelper messageHelper;

    @Override
    @DataScope(deptAlias = "aps_wo_material")
    public List<ApsWoMaterial> selectMaterialList(ApsWoMaterial material)
    {
        return materialMapper.selectMaterialList(material);
    }

    @Override
    public ApsWoMaterial selectMaterialById(Long materialReqId)
    {
        return materialMapper.selectMaterialById(materialReqId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertMaterial(ApsWoMaterial material)
    {
        if (StringUtils.isEmpty(material.getMaterialCode()))
        {
            throw new ServiceException("请填写物料编码");
        }
        if (material.getRequireQty() == null || material.getRequireQty().compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("需求数量必须大于0");
        }
        material.setSourceType("2");
        material.setRequireStatus("0");
        material.setCreateBy(SecurityUtils.getUsername());
        material.setCreateTime(DateUtils.getNowDate());
        return materialMapper.insertMaterial(material);
    }

    @Override
    public int updateMaterial(ApsWoMaterial material)
    {
        material.setUpdateBy(SecurityUtils.getUsername());
        return materialMapper.updateMaterial(material);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteMaterialByIds(Long[] materialReqIds)
    {
        return materialMapper.deleteMaterialByIds(materialReqIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void generateMaterialForWo(ApsWorkOrder wo, String operator)
    {
        if (wo == null || wo.getWoId() == null)
        {
            return;
        }
        // 幂等：重算前软删旧需求（未领料才允许重算，已领料的保留由调用方约束）
        materialMapper.deleteMaterialByWoId(wo.getWoId());
        ApsWoMaterial m = new ApsWoMaterial();
        m.setWoId(wo.getWoId());
        m.setWoNo(wo.getWoNo());
        m.setMaterialId(wo.getProductId());
        m.setMaterialCode(StringUtils.isNotEmpty(wo.getProductCode()) ? wo.getProductCode() : wo.getProductName());
        m.setMaterialName(wo.getProductName());
        m.setSpecModel(wo.getSpecModel());
        m.setUnit(wo.getUnit());
        m.setRequireQty(wo.getPlanQty() == null ? BigDecimal.ONE : wo.getPlanQty());
        m.setIssuedQty(BigDecimal.ZERO);
        m.setRequireStatus("0");
        m.setSourceType("1");
        m.setCreateBy(operator);
        m.setRemark("工单下发自动展开（单耗1）");
        materialMapper.insertMaterial(m);
        // 仓储领料待办（角色权限标识为空=推送全部已订阅用户，与平台消息机制一致）
        try
        {
            messageHelper.sendMessage("工单领料待办：" + wo.getWoNo(),
                    "生产工单【" + wo.getWoNo() + "】已下发，产品【" + wo.getProductName()
                            + "】需求数量 " + m.getRequireQty() + "，请安排领料出库。",
                    "4", "2", "aps", wo.getWoId(), "/aps/material", null, null, "物料需求");
        }
        catch (Exception ignore)
        {
            // 消息推送失败不阻断业务
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int issueMaterial(Long materialReqId, BigDecimal issueQty, String operator)
    {
        ApsWoMaterial exist = materialMapper.selectMaterialById(materialReqId);
        if (exist == null)
        {
            throw new ServiceException("物料需求不存在或已删除");
        }
        if ("2".equals(exist.getRequireStatus()))
        {
            throw new ServiceException("需求【" + exist.getMaterialCode() + "】已领齐，无需再回写");
        }
        if (issueQty == null || issueQty.compareTo(BigDecimal.ZERO) <= 0)
        {
            throw new ServiceException("本次领料数量必须大于0");
        }
        BigDecimal issued = (exist.getIssuedQty() == null ? BigDecimal.ZERO : exist.getIssuedQty()).add(issueQty);
        ApsWoMaterial up = new ApsWoMaterial();
        up.setMaterialReqId(materialReqId);
        up.setIssuedQty(issued);
        String status;
        boolean shortage;
        if (issued.compareTo(exist.getRequireQty()) >= 0)
        {
            status = "2"; // 已领齐
            shortage = false;
        }
        else if (issued.compareTo(BigDecimal.ZERO) > 0)
        {
            status = "1"; // 部分领料
            shortage = false;
        }
        else
        {
            status = exist.getRequireStatus();
            shortage = false;
        }
        up.setRequireStatus(status);
        up.setUpdateBy(operator);
        int rows = materialMapper.updateMaterial(up);
        // 缺口预警：回写数量不足且未领齐时提示采购线索（以备注记录缺口）
        BigDecimal gap = exist.getRequireQty().subtract(issued);
        if (gap.compareTo(BigDecimal.ZERO) > 0 && issued.compareTo(exist.getRequireQty()) < 0 && issueQty.compareTo(exist.getRequireQty()) < 0)
        {
            up.setRequireStatus("3");
            up.setRemark("缺口 " + gap + "（" + exist.getUnit() + "），可生成采购申请线索");
            materialMapper.updateMaterial(up);
            try
            {
                messageHelper.sendMessage("物料缺口预警：" + exist.getMaterialCode(),
                        "工单【" + exist.getWoNo() + "】物料【" + exist.getMaterialName() + "】需求 "
                                + exist.getRequireQty() + "，已领 " + issued + "，缺口 " + gap
                                + "，请评估生成采购申请。",
                        "2", "2", "aps", exist.getWoId(), "/aps/material", null, null, "物料需求");
            }
            catch (Exception ignore)
            {
                // 消息推送失败不阻断业务
            }
        }
        return rows;
    }
}
