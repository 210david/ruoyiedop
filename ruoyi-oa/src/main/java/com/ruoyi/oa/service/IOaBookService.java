package com.ruoyi.oa.service;

import java.util.List;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.oa.domain.OaBook;

public interface IOaBookService
{
    public OaBook selectOaBookById(Long bookId);

    public List<OaBook> selectOaBookList(OaBook oaBook);

    public int insertOaBook(OaBook oaBook);

    public int updateOaBook(OaBook oaBook);

    public int deleteOaBookByIds(Long[] bookIds);

    public AjaxResult importBook(List<OaBook> bookList, boolean updateSupport, String operName);
}
