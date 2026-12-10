package com.ruoyi.mms.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.mms.domain.MmsDevice;
import com.ruoyi.mms.mapper.MmsDeviceMapper;
import com.ruoyi.qms.domain.QmsGauge;
import com.ruoyi.qms.mapper.QmsGaugeMapper;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 称重工位设备管理 Controller
 *
 * 计量合规：工位新增/修改时同步登记/更新 qms_gauge 计量台账（电子秤），
 * 台账为历史合规记录，删除工位不删除台账。
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/mms/device")
public class MmsDeviceController extends BaseController
{
    @Autowired
    private MmsDeviceMapper deviceMapper;

    @Autowired
    private QmsGaugeMapper gaugeMapper;

    /** 电子秤登记进 QMS 计量台账（方案 §4.1 红线：电子秤登记进 qms_gauge） */
    private void syncGauge(MmsDevice device)
    {
        String gaugeNo = device.getDeviceCode() + "-SCALE";
        QmsGauge query = new QmsGauge();
        query.setGaugeNo(gaugeNo);
        List<QmsGauge> exist = gaugeMapper.selectGaugeList(query);
        QmsGauge gauge = new QmsGauge();
        gauge.setGaugeNo(gaugeNo);
        gauge.setGaugeName(device.getDeviceName() + "-电子秤");
        gauge.setGaugeType("电子秤");
        // 国标 6.5 感量要求：秤分度值 ≤50g
        gauge.setPrecisionVal("≤50g");
        gauge.setGaugeStatus("0");
        gauge.setStatus("0");
        gauge.setDelFlag("0");
        gauge.setDeptId(device.getDeptId());
        if (exist == null || exist.isEmpty())
        {
            gauge.setCreateBy(SecurityUtils.getUsername());
            gaugeMapper.insertGauge(gauge);
        }
        else
        {
            gauge.setGaugeId(exist.get(0).getGaugeId());
            gauge.setUpdateBy(SecurityUtils.getUsername());
            gaugeMapper.updateGauge(gauge);
        }
    }

    @PreAuthorize("@ss.hasPermi('mms:device:list')")
    @GetMapping("/list")
    public TableDataInfo list(MmsDevice device)
    {
        startPage();
        List<MmsDevice> list = deviceMapper.selectDeviceList(device);
        return getDataTable(list);
    }

    /** 导出称重工位 */
    @Log(title = "称重工位", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('mms:device:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, MmsDevice device)
    {
        List<MmsDevice> list = deviceMapper.selectDeviceList(device);
        ExcelUtil<MmsDevice> util = new ExcelUtil<>(MmsDevice.class);
        util.exportExcel(response, list, "称重工位数据");
    }

    @PreAuthorize("@ss.hasPermi('mms:device:query')")
    @GetMapping("/{id}")
    public AjaxResult getInfo(@PathVariable("id") Long id)
    {
        return AjaxResult.success(deviceMapper.selectDeviceById(id));
    }

    @PreAuthorize("@ss.hasPermi('mms:device:add')")
    @PostMapping
    public AjaxResult add(@RequestBody MmsDevice device)
    {
        if (deviceMapper.selectDeviceByCode(device.getDeviceCode()) != null)
        {
            return AjaxResult.error("工位编码已存在：" + device.getDeviceCode());
        }
        device.setCreateBy(SecurityUtils.getUsername());
        device.setDelFlag("0");
        device.setOnlineStatus("0");
        int rows = deviceMapper.insertDevice(device);
        syncGauge(deviceMapper.selectDeviceById(device.getId()));
        return toAjax(rows);
    }

    @PreAuthorize("@ss.hasPermi('mms:device:edit')")
    @PutMapping
    public AjaxResult edit(@RequestBody MmsDevice device)
    {
        device.setUpdateBy(SecurityUtils.getUsername());
        // 在线状态由心跳维护，管理端不允许直接改
        device.setOnlineStatus(null);
        int rows = deviceMapper.updateDevice(device);
        syncGauge(deviceMapper.selectDeviceById(device.getId()));
        return toAjax(rows);
    }

    @PreAuthorize("@ss.hasPermi('mms:device:remove')")
    @DeleteMapping("/{ids}")
    public AjaxResult remove(@PathVariable Long[] ids)
    {
        return toAjax(deviceMapper.deleteDeviceByIds(ids));
    }
}
