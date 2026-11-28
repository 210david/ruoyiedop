package com.ruoyi.mms.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mms.domain.MmsTool;
import com.ruoyi.mms.mapper.MmsToolMapper;
import com.ruoyi.mms.service.IMmsToolService;

/**
 * 用具台账 Service实现
 *
 * @author ruoyi
 */
@Service
public class MmsToolServiceImpl implements IMmsToolService
{
    @Autowired
    private MmsToolMapper toolMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public List<MmsTool> selectToolList(MmsTool tool)
    {
        return toolMapper.selectToolList(tool);
    }

    @Override
    public MmsTool selectToolById(Long toolId)
    {
        return toolMapper.selectToolById(toolId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertTool(MmsTool tool)
    {
        if (StringUtils.isEmpty(tool.getToolName()))
        {
            throw new ServiceException("用具名称不能为空");
        }
        checkCodeUnique(tool);
        // 状态默认在用
        if (StringUtils.isEmpty(tool.getStatus()))
        {
            tool.setStatus("1");
        }
        // 数量默认1
        if (tool.getTotalQty() == null)
        {
            tool.setTotalQty(1);
        }
        // 自动生成用具编号（通过编号规则 mms_tool 生成）
        if (StringUtils.isEmpty(tool.getToolCode()))
        {
            tool.setToolCode(mkNumberRuleService.generateNumber("mms_tool"));
        }
        tool.setDelFlag("0");
        tool.setCreateBy(SecurityUtils.getUsername());
        tool.setCreateTime(DateUtils.getNowDate());
        tool.setUpdateBy(SecurityUtils.getUsername());
        tool.setUpdateTime(DateUtils.getNowDate());
        return toolMapper.insertTool(tool);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateTool(MmsTool tool)
    {
        checkCodeUnique(tool);
        tool.setUpdateBy(SecurityUtils.getUsername());
        tool.setUpdateTime(DateUtils.getNowDate());
        return toolMapper.updateTool(tool);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteToolByIds(Long[] toolIds)
    {
        return toolMapper.deleteToolByIds(toolIds);
    }

    /**
     * 用具编号唯一性校验（排除自身）
     */
    private void checkCodeUnique(MmsTool tool)
    {
        if (StringUtils.isNotEmpty(tool.getToolCode()))
        {
            MmsTool query = new MmsTool();
            query.setToolCode(tool.getToolCode());
            List<MmsTool> existing = toolMapper.selectToolList(query);
            if (existing != null)
            {
                for (MmsTool item : existing)
                {
                    if (!item.getToolId().equals(tool.getToolId()))
                    {
                        throw new ServiceException("用具编号'" + tool.getToolCode() + "'已存在");
                    }
                }
            }
        }
    }
}
