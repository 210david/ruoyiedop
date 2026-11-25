package com.ruoyi.oa.mapper;

import java.util.List;
import com.ruoyi.oa.domain.OaBook;

public interface OaBookMapper
{
    public OaBook selectOaBookById(Long bookId);

    public OaBook selectOaBookByCode(String bookCode);

    public List<OaBook> selectOaBookList(OaBook oaBook);

    public int insertOaBook(OaBook oaBook);

    public int updateOaBook(OaBook oaBook);

    public int deleteOaBookByIds(Long[] bookIds);

    public int deleteOaBookById(Long bookId);
}
