package com.ruoyi.oa.service;

import java.util.List;
import com.ruoyi.oa.domain.OaTool;

public interface IOaToolService {
    public List<OaTool> selectOaToolList(OaTool tool);
    public OaTool selectOaToolById(Long toolId);
    public int insertOaTool(OaTool tool);
    public int updateOaTool(OaTool tool);
    public int deleteOaToolByIds(Long[] toolIds);
}
