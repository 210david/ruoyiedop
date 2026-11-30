package com.ruoyi.mk.controller;

import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.mk.domain.billing.BillReverseRequest;
import com.ruoyi.mk.service.IMkBillReverseService;

/**
 * 单据冲红（管理员/主管权限）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/billReverse")
public class MkBillReverseController extends BaseController
{
    @Autowired
    private IMkBillReverseService reverseService;

    /** 冲红：原单保留，生成镜像负数单并完成库存往来对冲 */
    @PreAuthorize("@ss.hasPermi('mk:billReverse:do')")
    @Log(title = "单据冲红", businessType = BusinessType.UPDATE)
    @PostMapping
    public AjaxResult reverse(@RequestBody BillReverseRequest request)
    {
        Map<String, Object> result = reverseService.reverse(request);
        return success(result);
    }
}
