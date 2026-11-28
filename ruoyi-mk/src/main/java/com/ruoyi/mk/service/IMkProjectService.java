package com.ruoyi.mk.service;

import java.util.List;
import com.ruoyi.mk.domain.MkProject;

/**
 * 销售项目Service接口
 *
 * @author ruoyi
 */
public interface IMkProjectService
{
    public List<MkProject> selectProjectList(MkProject project);

    public MkProject selectProjectById(Long projectId);

    public int insertProject(MkProject project);

    public int updateProject(MkProject project);

    public int deleteProjectByIds(Long[] projectIds);
}
