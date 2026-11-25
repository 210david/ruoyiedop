package com.ruoyi.oa.mapper;

import java.util.List;
import com.ruoyi.oa.domain.OaDocument;

public interface OaDocumentMapper
{
    public OaDocument selectOaDocumentById(Long docId);

    public OaDocument selectOaDocumentByCode(String docCode);

    public List<OaDocument> selectOaDocumentList(OaDocument oaDocument);

    public int insertOaDocument(OaDocument oaDocument);

    public int updateOaDocument(OaDocument oaDocument);

    public int deleteOaDocumentByIds(Long[] docIds);

    public int deleteOaDocumentById(Long docId);
}
