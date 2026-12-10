package com.ruoyi.mms.mapper;

import java.util.List;
import com.ruoyi.mms.domain.MmsLabelTemplate;

/**
 * 标签模板 Mapper
 *
 * @author ruoyi
 */
public interface MmsLabelTemplateMapper
{
    public List<MmsLabelTemplate> selectTemplateList(MmsLabelTemplate template);
    public MmsLabelTemplate selectTemplateById(Long id);
    public MmsLabelTemplate selectLatestByCode(String templateCode);
    public int insertTemplate(MmsLabelTemplate template);
    public int updateTemplate(MmsLabelTemplate template);
    public int deleteTemplateByIds(Long[] ids);
}
