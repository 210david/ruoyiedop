package com.ruoyi.mk.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.MkProject;
import com.ruoyi.mk.mapper.MkProjectMapper;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mk.service.IMkProjectService;

/**
 * 销售项目Service业务层处理
 *
 * @author ruoyi
 */
@Service
public class MkProjectServiceImpl implements IMkProjectService
{
    @Autowired
    private MkProjectMapper mkProjectMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public List<MkProject> selectProjectList(MkProject project)
    {
        return mkProjectMapper.selectProjectList(project);
    }

    @Override
    public MkProject selectProjectById(Long projectId)
    {
        return mkProjectMapper.selectProjectById(projectId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertProject(MkProject project)
    {
        // 项目名称唯一性校验
        MkProject check = new MkProject();
        check.setProjectName(project.getProjectName());
        for (MkProject exist : mkProjectMapper.selectProjectList(check))
        {
            if (!exist.getProjectId().equals(project.getProjectId()))
            {
                throw new ServiceException("项目名称'" + project.getProjectName() + "'已存在");
            }
        }
        // 自动生成项目编号
        if (StringUtils.isEmpty(project.getProjectNo()))
        {
            project.setProjectNo(mkNumberRuleService.generateNumber("mk_project"));
        }
        project.setCreateBy(SecurityUtils.getUsername());
        return mkProjectMapper.insertProject(project);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateProject(MkProject project)
    {
        // 项目名称唯一性校验（排除自身）
        MkProject check = new MkProject();
        check.setProjectName(project.getProjectName());
        for (MkProject exist : mkProjectMapper.selectProjectList(check))
        {
            if (!exist.getProjectId().equals(project.getProjectId()))
            {
                throw new ServiceException("项目名称'" + project.getProjectName() + "'已存在");
            }
        }
        project.setUpdateBy(SecurityUtils.getUsername());
        return mkProjectMapper.updateProject(project);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteProjectByIds(Long[] projectIds)
    {
        return mkProjectMapper.deleteProjectByIds(projectIds);
    }
}
