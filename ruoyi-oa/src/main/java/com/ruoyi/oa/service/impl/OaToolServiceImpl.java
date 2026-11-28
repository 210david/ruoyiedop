package com.ruoyi.oa.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.oa.domain.OaTool;
import com.ruoyi.oa.mapper.OaToolMapper;
import com.ruoyi.oa.service.IOaToolService;

/**
 * 常用工具 Service实现
 *
 * @author ruoyi
 */
@Service
public class OaToolServiceImpl implements IOaToolService
{
    @Autowired
    private OaToolMapper toolMapper;

    @Override
    public List<OaTool> selectOaToolList(OaTool tool)
    {
        return toolMapper.selectOaToolList(tool);
    }

    @Override
    public OaTool selectOaToolById(Long toolId)
    {
        return toolMapper.selectOaToolById(toolId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertOaTool(OaTool tool)
    {
        if (StringUtils.isEmpty(tool.getToolName()))
        {
            throw new ServiceException("工具名称不能为空");
        }
        if (StringUtils.isEmpty(tool.getToolUrl()))
        {
            throw new ServiceException("工具地址不能为空");
        }
        // 状态默认启用
        if (StringUtils.isEmpty(tool.getStatus()))
        {
            tool.setStatus("0");
        }
        // 排序默认0
        if (tool.getSortNo() == null)
        {
            tool.setSortNo(0);
        }
        tool.setDelFlag("0");
        tool.setCreateBy(SecurityUtils.getUsername());
        tool.setCreateTime(DateUtils.getNowDate());
        tool.setUpdateBy(SecurityUtils.getUsername());
        tool.setUpdateTime(DateUtils.getNowDate());
        return toolMapper.insertOaTool(tool);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateOaTool(OaTool tool)
    {
        tool.setUpdateBy(SecurityUtils.getUsername());
        tool.setUpdateTime(DateUtils.getNowDate());
        return toolMapper.updateOaTool(tool);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteOaToolByIds(Long[] toolIds)
    {
        return toolMapper.deleteOaToolByIds(toolIds);
    }
}
