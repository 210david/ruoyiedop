package com.ruoyi.mms.mapper;

import java.util.List;
import com.ruoyi.mms.domain.MmsTool;

public interface MmsToolMapper {
    public List<MmsTool> selectToolList(MmsTool tool);
    public MmsTool selectToolById(Long toolId);
    public int insertTool(MmsTool tool);
    public int updateTool(MmsTool tool);
    public int deleteToolByIds(Long[] toolIds);
}
