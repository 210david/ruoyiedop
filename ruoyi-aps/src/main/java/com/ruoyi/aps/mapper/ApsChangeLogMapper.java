package com.ruoyi.aps.mapper;

import java.util.List;
import com.ruoyi.aps.domain.ApsChangeLog;

/**
 * 计划变更记录 Mapper 接口
 *
 * @author ruoyi
 */
public interface ApsChangeLogMapper
{
    public List<ApsChangeLog> selectChangeList(ApsChangeLog change);

    public int insertChangeLog(ApsChangeLog change);
}
