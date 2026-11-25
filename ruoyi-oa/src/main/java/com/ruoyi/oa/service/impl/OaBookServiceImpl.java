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
import com.ruoyi.oa.domain.OaBook;
import com.ruoyi.oa.mapper.OaBookMapper;
import com.ruoyi.oa.service.IOaBookService;

@Service
public class OaBookServiceImpl implements IOaBookService
{
    @Autowired
    private OaBookMapper oaBookMapper;

    @Override
    public OaBook selectOaBookById(Long bookId) { return oaBookMapper.selectOaBookById(bookId); }

    @Override
    public List<OaBook> selectOaBookList(OaBook oaBook) { return oaBookMapper.selectOaBookList(oaBook); }

    @Override
    public int insertOaBook(OaBook oaBook)
    {
        if (oaBook.getTotalQty() == null) { oaBook.setTotalQty(1); }
        if (oaBook.getAvailableQty() == null) { oaBook.setAvailableQty(oaBook.getTotalQty()); }
        refreshStatus(oaBook);
        return oaBookMapper.insertOaBook(oaBook);
    }

    @Override
    public int updateOaBook(OaBook oaBook)
    {
        refreshStatus(oaBook);
        return oaBookMapper.updateOaBook(oaBook);
    }

    @Override
    public int deleteOaBookByIds(Long[] bookIds) { return oaBookMapper.deleteOaBookByIds(bookIds); }

    @Override
    public AjaxResult importBook(List<OaBook> bookList, boolean updateSupport, String operName)
    {
        if (StringUtils.isEmpty(bookList))
        {
            throw new ServiceException("导入图书数据不能为空！");
        }
        int successNum = 0;
        int failureNum = 0;
        List<Map<String, Object>> successList = new ArrayList<>();
        List<Map<String, Object>> failureList = new ArrayList<>();
        for (OaBook book : bookList)
        {
            try
            {
                if (StringUtils.isEmpty(book.getBookName()))
                {
                    throw new ServiceException("图书名称不能为空");
                }
                if (book.getTotalQty() == null) { book.setTotalQty(1); }
                if (book.getAvailableQty() == null) { book.setAvailableQty(book.getTotalQty()); }
                if (book.getAvailableQty() > book.getTotalQty())
                {
                    throw new ServiceException("可借册数不能大于馆藏册数");
                }
                if (StringUtils.isEmpty(book.getStatus()))
                {
                    book.setStatus("0");
                }
                else if (StringUtils.isEmpty(DictUtils.getDictLabel("oa_book_status", book.getStatus())))
                {
                    throw new ServiceException("图书状态【" + book.getStatus() + "】不存在");
                }
                refreshStatus(book);
                OaBook exist = StringUtils.isNotEmpty(book.getBookCode())
                        ? oaBookMapper.selectOaBookByCode(book.getBookCode()) : null;
                if (exist != null)
                {
                    if (!updateSupport)
                    {
                        throw new ServiceException("图书编号【" + book.getBookCode() + "】已存在");
                    }
                    book.setBookId(exist.getBookId());
                    book.setUpdateBy(operName);
                    oaBookMapper.updateOaBook(book);
                    successNum++;
                    successList.add(buildItem(book.getBookName(), "更新成功"));
                }
                else
                {
                    book.setCreateBy(operName);
                    oaBookMapper.insertOaBook(book);
                    successNum++;
                    successList.add(buildItem(book.getBookName(), "新增成功"));
                }
            }
            catch (Exception e)
            {
                failureNum++;
                failureList.add(buildItem(book.getBookName(), e.getMessage()));
            }
        }
        return importResult("图书台账", successNum, failureNum, successList, failureList);
    }

    /** 按可借册数自动刷新在库状态（停用除外） */
    private void refreshStatus(OaBook book)
    {
        if ("2".equals(book.getStatus())) { return; }
        if (book.getTotalQty() != null && book.getAvailableQty() != null && book.getAvailableQty() <= 0)
        {
            book.setStatus("1");
        }
        else
        {
            book.setStatus("0");
        }
    }

    private Map<String, Object> buildItem(String name, String msg)
    {
        java.util.Map<String, Object> item = new java.util.LinkedHashMap<>();
        item.put("bookName", name);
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
