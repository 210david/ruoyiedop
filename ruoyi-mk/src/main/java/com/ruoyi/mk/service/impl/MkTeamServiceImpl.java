package com.ruoyi.mk.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.MkTeam;
import com.ruoyi.mk.mapper.MkTeamMapper;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.mk.service.IMkTeamService;

/**
 * 销售团队Service业务层处理
 *
 * @author ruoyi
 */
@Service
public class MkTeamServiceImpl implements IMkTeamService
{
    @Autowired
    private MkTeamMapper mkTeamMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public List<MkTeam> selectTeamList(MkTeam team)
    {
        return mkTeamMapper.selectTeamList(team);
    }

    @Override
    public MkTeam selectTeamById(Long teamId)
    {
        MkTeam team = mkTeamMapper.selectTeamById(teamId);
        if (team != null)
        {
            team.setMemberList(mkTeamMapper.selectTeamMembers(teamId));
        }
        return team;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertTeam(MkTeam team)
    {
        if (StringUtils.isEmpty(team.getTeamNo()))
        {
            team.setTeamNo(mkNumberRuleService.generateNumber("mk_team"));
        }
        team.setCreateBy(SecurityUtils.getUsername());
        int rows = mkTeamMapper.insertTeam(team);
        saveMembers(team);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateTeam(MkTeam team)
    {
        team.setUpdateBy(SecurityUtils.getUsername());
        int rows = mkTeamMapper.updateTeam(team);
        if (team.getMemberList() != null)
        {
            // 全量替换成员（软删旧成员后重建）
            mkTeamMapper.deleteTeamMembers(team.getTeamId());
            saveMembers(team);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteTeamByIds(Long[] teamIds)
    {
        return mkTeamMapper.deleteTeamByIds(teamIds);
    }

    /** 保存成员并刷新成员数量 */
    private void saveMembers(MkTeam team)
    {
        if (team.getMemberList() == null)
        {
            return;
        }
        int count = 0;
        for (var member : team.getMemberList())
        {
            if (member.getUserId() == null)
            {
                continue;
            }
            member.setTeamId(team.getTeamId());
            mkTeamMapper.insertTeamMember(member);
            count++;
        }
        MkTeam refresh = new MkTeam();
        refresh.setTeamId(team.getTeamId());
        // member_count 通过 updateTeam 的动态 SQL 不在白名单中，这里用 SQL 直接刷新
        mkTeamMapper.updateTeam(refresh);
        mkTeamMapper.refreshMemberCount(team.getTeamId());
    }
}
