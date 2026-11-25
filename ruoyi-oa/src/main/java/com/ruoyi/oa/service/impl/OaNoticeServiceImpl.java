package com.ruoyi.oa.service.impl;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DictUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.oa.domain.OaNotice;
import com.ruoyi.oa.mapper.OaNoticeMapper;
import com.ruoyi.oa.service.IOaNoticeService;

@Service
public class OaNoticeServiceImpl implements IOaNoticeService
{
    @Autowired
    private OaNoticeMapper oaNoticeMapper;

    @Override
    public OaNotice selectOaNoticeById(Long noticeId) { return oaNoticeMapper.selectOaNoticeById(noticeId); }

    @Override
    public List<OaNotice> selectOaNoticeList(OaNotice oaNotice) { return oaNoticeMapper.selectOaNoticeList(oaNotice); }

    @Override
    public int insertOaNotice(OaNotice oaNotice)
    {
        if ("1".equals(oaNotice.getStatus()) && oaNotice.getPublishTime() == null)
        {
            oaNotice.setPublishTime(new java.util.Date());
        }
        return oaNoticeMapper.insertOaNotice(oaNotice);
    }

    @Override
    public int updateOaNotice(OaNotice oaNotice)
    {
        OaNotice exist = oaNoticeMapper.selectOaNoticeById(oaNotice.getNoticeId());
        if (exist != null && "1".equals(oaNotice.getStatus()) && "0".equals(exist.getStatus()) && oaNotice.getPublishTime() == null)
        {
            oaNotice.setPublishTime(new java.util.Date());
        }
        return oaNoticeMapper.updateOaNotice(oaNotice);
    }

    @Override
    public int deleteOaNoticeByIds(Long[] noticeIds) { return oaNoticeMapper.deleteOaNoticeByIds(noticeIds); }

    @Override
    public AjaxResult importNotice(List<OaNotice> noticeList, boolean updateSupport, String operName)
    {
        if (StringUtils.isEmpty(noticeList))
        {
            throw new ServiceException("导入公告数据不能为空！");
        }
        int successNum = 0;
        int failureNum = 0;
        List<Map<String, Object>> successList = new ArrayList<>();
        List<Map<String, Object>> failureList = new ArrayList<>();
        for (OaNotice notice : noticeList)
        {
            try
            {
                if (StringUtils.isEmpty(notice.getTitle()))
                {
                    throw new ServiceException("公告标题不能为空");
                }
                if (StringUtils.isEmpty(notice.getStatus()))
                {
                    notice.setStatus("0");
                }
                else if (StringUtils.isEmpty(DictUtils.getDictLabel("oa_notice_status", notice.getStatus())))
                {
                    throw new ServiceException("公告状态【" + notice.getStatus() + "】不存在");
                }
                if (StringUtils.isNotEmpty(notice.getNoticeType())
                        && StringUtils.isEmpty(DictUtils.getDictLabel("oa_notice_type", notice.getNoticeType())))
                {
                    throw new ServiceException("公告类型【" + notice.getNoticeType() + "】不存在");
                }
                OaNotice exist = oaNoticeMapper.selectOaNoticeByTitle(notice.getTitle());
                if (exist != null)
                {
                    if (!updateSupport)
                    {
                        throw new ServiceException("公告标题【" + notice.getTitle() + "】已存在");
                    }
                    notice.setNoticeId(exist.getNoticeId());
                    notice.setUpdateBy(operName);
                    oaNoticeMapper.updateOaNotice(notice);
                    successNum++;
                    successList.add(buildItem(notice.getTitle(), "更新成功"));
                }
                else
                {
                    notice.setCreateBy(operName);
                    oaNoticeMapper.insertOaNotice(notice);
                    successNum++;
                    successList.add(buildItem(notice.getTitle(), "新增成功"));
                }
            }
            catch (Exception e)
            {
                failureNum++;
                failureList.add(buildItem(notice.getTitle(), e.getMessage()));
            }
        }
        return importResult("通知公告", successNum, failureNum, successList, failureList);
    }

    private Map<String, Object> buildItem(String name, String msg)
    {
        java.util.Map<String, Object> item = new java.util.LinkedHashMap<>();
        item.put("title", name);
        item.put("result", msg.contains("成功") ? msg : "导入失败");
        item.put("errorReason", msg.contains("成功") ? "" : msg);
        return item;
    }

    private AjaxResult importResult(String label, int successNum, int failureNum,
                                    List<Map<String, Object>> successList, List<Map<String, Object>> failureList)
    {
        Map<String, Object> data = new java.util.LinkedHashMap<>();
        data.put("successNum", successNum);
        data.put("failureNum", failureNum);
        data.put("successList", successList);
        data.put("failureList", failureList);
        String msg = label + "导入完成：成功 " + successNum + " 条，失败 " + failureNum + " 条";
        return AjaxResult.success(msg, data);
    }
}
