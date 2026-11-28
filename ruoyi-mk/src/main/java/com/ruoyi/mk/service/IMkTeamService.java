package com.ruoyi.mk.service;

import java.util.List;
import com.ruoyi.mk.domain.MkTeam;

/**
 * 销售团队Service接口
 *
 * @author ruoyi
 */
public interface IMkTeamService
{
    public List<MkTeam> selectTeamList(MkTeam team);

    public MkTeam selectTeamById(Long teamId);

    public int insertTeam(MkTeam team);

    public int updateTeam(MkTeam team);

    public int deleteTeamByIds(Long[] teamIds);
}
