package com.ruoyi.oa.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.oa.domain.OaNotice;
import com.ruoyi.oa.service.IOaNoticeService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 通知公告管理
 */
@RestController
@RequestMapping("/oa/notice")
public class OaNoticeController extends BaseController
{
    @Autowired
    private IOaNoticeService oaNoticeService;

    @PreAuthorize("@ss.hasPermi('oa:notice:list')")
    @GetMapping("/list")
    public TableDataInfo list(OaNotice oaNotice)
    {
        startPage();
        List<OaNotice> list = oaNoticeService.selectOaNoticeList(oaNotice);
        return getDataTable(list);
    }

    @Log(title = "通知公告", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('oa:notice:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, OaNotice oaNotice)
    {
        List<OaNotice> list = oaNoticeService.selectOaNoticeList(oaNotice);
        ExcelUtil<OaNotice> util = new ExcelUtil<>(OaNotice.class);
        util.exportExcel(response, list, "通知公告");
    }

    @Log(title = "通知公告", businessType = BusinessType.IMPORT)
    @PreAuthorize("@ss.hasPermi('oa:notice:import')")
    @PostMapping("/importData")
    public AjaxResult importData(MultipartFile file, boolean updateSupport) throws Exception
    {
        ExcelUtil<OaNotice> util = new ExcelUtil<>(OaNotice.class);
        List<OaNotice> noticeList = util.importExcel(file.getInputStream());
        return oaNoticeService.importNotice(noticeList, updateSupport, getUsername());
    }

    @PostMapping("/importTemplate")
    public void importTemplate(HttpServletResponse response)
    {
        ExcelUtil<OaNotice> util = new ExcelUtil<>(OaNotice.class);
        util.importTemplateExcel(response, "通知公告");
    }

    @PreAuthorize("@ss.hasPermi('oa:notice:query')")
    @GetMapping(value = "/{noticeId}")
    public AjaxResult getInfo(@PathVariable("noticeId") Long noticeId)
    {
        return AjaxResult.success(oaNoticeService.selectOaNoticeById(noticeId));
    }

    @PreAuthorize("@ss.hasPermi('oa:notice:add')")
    @Log(title = "通知公告", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody OaNotice oaNotice)
    {
        oaNotice.setCreateBy(getUsername());
        if (StringUtils.isEmpty(oaNotice.getPublisher()))
        {
            oaNotice.setPublisher(getUsername());
        }
        return toAjax(oaNoticeService.insertOaNotice(oaNotice));
    }

    @PreAuthorize("@ss.hasPermi('oa:notice:edit')")
    @Log(title = "通知公告", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody OaNotice oaNotice)
    {
        oaNotice.setUpdateBy(getUsername());
        return toAjax(oaNoticeService.updateOaNotice(oaNotice));
    }

    @PreAuthorize("@ss.hasPermi('oa:notice:remove')")
    @Log(title = "通知公告", businessType = BusinessType.DELETE)
    @DeleteMapping("/{noticeIds}")
    public AjaxResult remove(@PathVariable Long[] noticeIds)
    {
        return toAjax(oaNoticeService.deleteOaNoticeByIds(noticeIds));
    }
}
