package com.ruoyi.mk.mapper;

import java.util.List;
import com.ruoyi.mk.domain.MkProject;

/**
 * 销售项目Mapper接口
 *
 * @author ruoyi
 */
public interface MkProjectMapper
{
    public List<MkProject> selectProjectList(MkProject project);

    public MkProject selectProjectById(Long projectId);

    public int insertProject(MkProject project);

    public int updateProject(MkProject project);

    public int deleteProjectByIds(Long[] projectIds);
}
