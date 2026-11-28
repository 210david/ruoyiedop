package com.ruoyi.mk.mapper;

import java.util.List;
import com.ruoyi.mk.domain.MkTeam;
import com.ruoyi.mk.domain.MkTeamMember;

/**
 * 销售团队Mapper接口
 *
 * @author ruoyi
 */
public interface MkTeamMapper
{
    public List<MkTeam> selectTeamList(MkTeam team);

    public MkTeam selectTeamById(Long teamId);

    public int insertTeam(MkTeam team);

    public int updateTeam(MkTeam team);

    public int deleteTeamByIds(Long[] teamIds);

    public List<MkTeamMember> selectTeamMembers(Long teamId);

    public int insertTeamMember(MkTeamMember member);

    public int updateTeamMember(MkTeamMember member);

    public int deleteTeamMembers(Long teamId);

    public int refreshMemberCount(Long teamId);
}
