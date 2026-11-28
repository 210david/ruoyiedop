package com.ruoyi.mms.service;

import java.util.List;
import com.ruoyi.mms.domain.MmsTool;

public interface IMmsToolService {
    public List<MmsTool> selectToolList(MmsTool tool);
    public MmsTool selectToolById(Long toolId);
    public int insertTool(MmsTool tool);
    public int updateTool(MmsTool tool);
    public int deleteToolByIds(Long[] toolIds);
}
