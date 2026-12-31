package com.ruoyi.aps.mapper;

import java.util.List;
import com.ruoyi.aps.domain.ApsDemand;

/**
 * 待排产需求 Mapper 接口
 *
 * @author ruoyi
 */
public interface ApsDemandMapper
{
    public List<ApsDemand> selectDemandList(ApsDemand demand);

    public ApsDemand selectDemandById(Long demandId);

    public int insertDemand(ApsDemand demand);

    public int updateDemand(ApsDemand demand);

    public int deleteDemandByIds(Long[] demandIds);
}
