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
import com.ruoyi.oa.domain.OaDocument;
import com.ruoyi.oa.mapper.OaDocumentMapper;
import com.ruoyi.oa.service.IOaDocumentService;

@Service
public class OaDocumentServiceImpl implements IOaDocumentService
{
    @Autowired
    private OaDocumentMapper oaDocumentMapper;

    @Override
    public OaDocument selectOaDocumentById(Long docId) { return oaDocumentMapper.selectOaDocumentById(docId); }

    @Override
    public List<OaDocument> selectOaDocumentList(OaDocument oaDocument) { return oaDocumentMapper.selectOaDocumentList(oaDocument); }

    @Override
    public int insertOaDocument(OaDocument oaDocument)
    {
        if (StringUtils.isEmpty(oaDocument.getStatus())) { oaDocument.setStatus("0"); }
        return oaDocumentMapper.insertOaDocument(oaDocument);
    }

    @Override
    public int updateOaDocument(OaDocument oaDocument) { return oaDocumentMapper.updateOaDocument(oaDocument); }

    @Override
    public int deleteOaDocumentByIds(Long[] docIds) { return oaDocumentMapper.deleteOaDocumentByIds(docIds); }

    @Override
    public AjaxResult importDocument(List<OaDocument> docList, boolean updateSupport, String operName)
    {
        if (StringUtils.isEmpty(docList))
        {
            throw new ServiceException("导入文档数据不能为空！");
        }
        int successNum = 0;
        int failureNum = 0;
        List<Map<String, Object>> successList = new ArrayList<>();
        List<Map<String, Object>> failureList = new ArrayList<>();
        for (OaDocument doc : docList)
        {
            try
            {
                if (StringUtils.isEmpty(doc.getDocName()))
                {
                    throw new ServiceException("文档名称不能为空");
                }
                if (StringUtils.isEmpty(doc.getStatus()))
                {
                    doc.setStatus("0");
                }
                else if (StringUtils.isEmpty(DictUtils.getDictLabel("oa_doc_status", doc.getStatus())))
                {
                    throw new ServiceException("文档状态【" + doc.getStatus() + "】不存在");
                }
                if (StringUtils.isNotEmpty(doc.getDocLevel())
                        && StringUtils.isEmpty(DictUtils.getDictLabel("oa_doc_level", doc.getDocLevel())))
                {
                    throw new ServiceException("文档密级【" + doc.getDocLevel() + "】不存在");
                }
                OaDocument exist = StringUtils.isNotEmpty(doc.getDocCode())
                        ? oaDocumentMapper.selectOaDocumentByCode(doc.getDocCode()) : null;
                if (exist != null)
                {
                    if (!updateSupport)
                    {
                        throw new ServiceException("文档编号【" + doc.getDocCode() + "】已存在");
                    }
                    doc.setDocId(exist.getDocId());
                    doc.setUpdateBy(operName);
                    oaDocumentMapper.updateOaDocument(doc);
                    successNum++;
                    successList.add(buildItem(doc.getDocName(), "更新成功"));
                }
                else
                {
                    doc.setCreateBy(operName);
                    oaDocumentMapper.insertOaDocument(doc);
                    successNum++;
                    successList.add(buildItem(doc.getDocName(), "新增成功"));
                }
            }
            catch (Exception e)
            {
                failureNum++;
                failureList.add(buildItem(doc.getDocName(), e.getMessage()));
            }
        }
        return importResult("文档台账", successNum, failureNum, successList, failureList);
    }

    private Map<String, Object> buildItem(String name, String msg)
    {
        java.util.Map<String, Object> item = new java.util.LinkedHashMap<>();
        item.put("docName", name);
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
