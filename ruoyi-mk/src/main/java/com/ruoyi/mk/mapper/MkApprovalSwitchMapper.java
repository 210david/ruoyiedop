package com.ruoyi.mk.mapper;

import java.util.List;
import com.ruoyi.mk.domain.MkApprovalSwitch;

/**
 * 业务审批开关 Mapper接口
 *
 * @author ruoyi
 */
public interface MkApprovalSwitchMapper
{
    public List<MkApprovalSwitch> selectSwitchList(MkApprovalSwitch sw);

    public MkApprovalSwitch selectSwitchByKey(String switchKey);

    public MkApprovalSwitch selectSwitchById(Long switchId);

    public int updateSwitch(MkApprovalSwitch sw);
}
