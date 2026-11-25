package com.ruoyi.oa.mapper;

import java.util.List;
import com.ruoyi.oa.domain.OaNotice;

public interface OaNoticeMapper
{
    public OaNotice selectOaNoticeById(Long noticeId);

    public OaNotice selectOaNoticeByTitle(String title);

    public List<OaNotice> selectOaNoticeList(OaNotice oaNotice);

    public int insertOaNotice(OaNotice oaNotice);

    public int updateOaNotice(OaNotice oaNotice);

    public int deleteOaNoticeByIds(Long[] noticeIds);

    public int deleteOaNoticeById(Long noticeId);
}
