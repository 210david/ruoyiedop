package com.ruoyi.oa.service;

import java.util.List;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.oa.domain.OaDocument;

public interface IOaDocumentService
{
    public OaDocument selectOaDocumentById(Long docId);

    public List<OaDocument> selectOaDocumentList(OaDocument oaDocument);

    public int insertOaDocument(OaDocument oaDocument);

    public int updateOaDocument(OaDocument oaDocument);

    public int deleteOaDocumentByIds(Long[] docIds);

    public AjaxResult importDocument(List<OaDocument> docList, boolean updateSupport, String operName);
}
