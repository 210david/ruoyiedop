package com.ruoyi.mk.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.mk.domain.MkCustomerPrice;
import com.ruoyi.mk.domain.MkPriceLog;
import com.ruoyi.mk.service.IMkCustomerPriceService;

import java.util.Map;
import java.util.HashMap;

/**
 * 客户商品价格（客户×商品默认价，方案B）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mk/customerPrice")
public class MkCustomerPriceController extends BaseController
{
    @Autowired
    private IMkCustomerPriceService priceService;

    @PreAuthorize("@ss.hasPermi('mk:customerPrice:list')")
    @GetMapping("/list")
    public AjaxResult list(MkCustomerPrice price)
    {
        return success(priceService.selectPriceList(price));
    }

    @PreAuthorize("@ss.hasPermi('mk:customerPrice:query')")
    @GetMapping("/{priceId}")
    public AjaxResult getInfo(@PathVariable Long priceId)
    {
        return success(priceService.selectPriceById(priceId));
    }

    /** 按客户查询全部商品默认价（价格维护页右表） */
    @PreAuthorize("@ss.hasPermi('mk:customerPrice:list')")
    @GetMapping("/customer/{customerId}")
    public AjaxResult listByCustomer(@PathVariable Long customerId)
    {
        MkCustomerPrice q = new MkCustomerPrice();
        q.setCustomerId(customerId);
        return success(priceService.selectPriceList(q));
    }

    /** 批量保存某客户的一批商品价格（价格政策页行内维护默认售价亦复用此接口） */
    @PreAuthorize("@ss.hasAnyPermi('mk:customerPrice:edit,marketing:price:edit')")
    @Log(title = "客户商品价格", businessType = BusinessType.UPDATE)
    @PostMapping("/batchSave/{customerId}")
    public AjaxResult batchSave(@PathVariable Long customerId, @RequestBody List<MkCustomerPrice> prices)
    {
        return toAjax(priceService.batchSave(customerId, prices, getUsername()));
    }

    @PreAuthorize("@ss.hasPermi('mk:customerPrice:add')")
    @Log(title = "客户商品价格", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@RequestBody MkCustomerPrice price)
    {
        price.setCreateBy(getUsername());
        return toAjax(priceService.insertPrice(price));
    }

    @PreAuthorize("@ss.hasPermi('mk:customerPrice:edit')")
    @Log(title = "客户商品价格", businessType = BusinessType.UPDATE)
    @PutMapping
    public AjaxResult edit(@RequestBody MkCustomerPrice price)
    {
        price.setUpdateBy(getUsername());
        return toAjax(priceService.updatePrice(price));
    }

    @PreAuthorize("@ss.hasPermi('mk:customerPrice:remove')")
    @Log(title = "客户商品价格", businessType = BusinessType.DELETE)
    @DeleteMapping("/{priceIds}")
    public AjaxResult remove(@PathVariable Long[] priceIds)
    {
        return toAjax(priceService.deletePriceByIds(priceIds));
    }

    /** 价格变更日志（可按客户/商品/类型过滤；价格政策页按行查看，随政策查询权限开放） */
    @PreAuthorize("@ss.hasAnyPermi('mk:customerPrice:list,marketing:price:query')")
    @GetMapping("/log/list")
    public AjaxResult logList(MkPriceLog log)
    {
        startPage();
        return success(priceLogMapperProxyList(log));
    }

    /** 单据取价（开单/退货/换货前端带价用） */
    @PreAuthorize("@ss.hasPermi('mk:customerPrice:list')")
    @GetMapping("/getDefault")
    public AjaxResult getDefaultPrice(@RequestParam Long customerId, @RequestParam Long materialId)
    {
        java.math.BigDecimal price = priceService.getDefaultPrice(customerId, materialId);
        Map<String, Object> data = new HashMap<>();
        data.put("customerId", customerId);
        data.put("materialId", materialId);
        data.put("defaultPrice", price);
        return success(data);
    }

    /** 方案B回写（销售开单保存时调用） */
    @PreAuthorize("@ss.hasPermi('mk:order:add')")
    @PostMapping("/writeback")
    public AjaxResult writeback(@RequestBody MkPriceWriteback body)
    {
        boolean ok = priceService.writebackPrice(body.getCustomerId(), body.getMaterialId(), body.getNewPrice(), body.getOrderNo(), getUsername());
        Map<String, Object> data = new HashMap<>();
        data.put("written", ok);
        return success(data);
    }

    /** Excel 导入客户商品价格（客户名称 + 商品编码 + 默认单价；价格政策页导入按钮亦复用此接口） */
    @PreAuthorize("@ss.hasAnyPermi('mk:customerPrice:import,marketing:price:edit')")
    @Log(title = "客户商品价格", businessType = BusinessType.IMPORT)
    @PostMapping("/importData")
    public AjaxResult importData(org.springframework.web.multipart.MultipartFile file) throws Exception
    {
        com.ruoyi.common.utils.poi.ExcelUtil<MkCustomerPrice> util = new com.ruoyi.common.utils.poi.ExcelUtil<>(MkCustomerPrice.class);
        List<MkCustomerPrice> list = util.importExcel(file.getInputStream());
        return priceService.importPrices(list, getUsername());
    }

    /** 查角色已授权的客户分类节点（价格权限） */
    @PreAuthorize("@ss.hasPermi('mk:customerPrice:auth')")
    @GetMapping("/auth/{roleId}")
    public AjaxResult getAuth(@PathVariable Long roleId)
    {
        return success(priceService.selectAuthCategoryIds(roleId));
    }

    /** 保存角色的价格授权（客户分类节点全量覆盖） */
    @PreAuthorize("@ss.hasPermi('mk:customerPrice:auth')")
    @Log(title = "客户商品价格授权", businessType = BusinessType.UPDATE)
    @PostMapping("/auth/{roleId}")
    public AjaxResult saveAuth(@PathVariable Long roleId, @RequestBody List<Long> categoryIds)
    {
        return toAjax(priceService.saveAuth(roleId, categoryIds, getUsername()));
    }

    /** 回写请求体 */
    public static class MkPriceWriteback
    {
        private Long customerId;
        private Long materialId;
        private java.math.BigDecimal newPrice;
        private String orderNo;
        public Long getCustomerId() { return customerId; }
        public void setCustomerId(Long customerId) { this.customerId = customerId; }
        public Long getMaterialId() { return materialId; }
        public void setMaterialId(Long materialId) { this.materialId = materialId; }
        public java.math.BigDecimal getNewPrice() { return newPrice; }
        public void setNewPrice(java.math.BigDecimal newPrice) { this.newPrice = newPrice; }
        public String getOrderNo() { return orderNo; }
        public void setOrderNo(String orderNo) { this.orderNo = orderNo; }
    }

    @Autowired
    private com.ruoyi.mk.mapper.MkPriceLogMapper priceLogMapper;

    private Object priceLogMapperProxyList(MkPriceLog log)
    {
        return priceLogMapper.selectLogList(log);
    }
}
