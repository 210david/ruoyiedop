package com.ruoyi.oa.service;

import java.util.List;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.oa.domain.OaNotice;

public interface IOaNoticeService
{
    public OaNotice selectOaNoticeById(Long noticeId);

    public List<OaNotice> selectOaNoticeList(OaNotice oaNotice);

    public int insertOaNotice(OaNotice oaNotice);

    public int updateOaNotice(OaNotice oaNotice);

    public int deleteOaNoticeByIds(Long[] noticeIds);

    public AjaxResult importNotice(List<OaNotice> noticeList, boolean updateSupport, String operName);
}
