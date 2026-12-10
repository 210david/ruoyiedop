package com.ruoyi.mms.controller;

import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Anonymous;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mms.domain.MmsDevice;
import com.ruoyi.mms.domain.MmsDispatch;
import com.ruoyi.mms.domain.MmsRoll;
import com.ruoyi.mms.domain.MmsWorkOrderAuditLog;
import com.ruoyi.mms.mapper.MmsDeviceMapper;
import com.ruoyi.mms.mapper.MmsDispatchMapper;
import com.ruoyi.mms.mapper.MmsWorkOrderMapper;
import com.ruoyi.mms.service.IMmsRollService;

/**
 * 称重打标(MES工位) 开放接口
 * 路径前缀：/openapi/v1/mes
 * 鉴权方式：请求头 X-API-Key（由OpenApiInterceptor统一校验，一工位一Key）
 *
 * 红线：Agent 不持有判定逻辑；重放/篡改授权号在后端被拒；时间以服务器时间为准。
 *
 * @author ruoyi
 */
@Anonymous
@RestController
@RequestMapping("/openapi/v1/mes")
public class OpenMesController extends BaseController
{
    @Autowired
    private IMmsRollService rollService;

    @Autowired
    private MmsDeviceMapper deviceMapper;

    @Autowired
    private MmsDispatchMapper dispatchMapper;

    @Autowired
    private MmsWorkOrderMapper workOrderMapper;

    /** 取当前工位称重任务（单工单返回待确认态，多工单返回候选列表） */
    @GetMapping("/agent/task")
    public AjaxResult task(@RequestParam("deviceCode") String deviceCode)
    {
        return AjaxResult.success(rollService.getTask(deviceCode));
    }

    /** 提交称重并判定（幂等键 workOrderId+deviceCode+agentSeq） */
    @PostMapping("/agent/weigh")
    public AjaxResult weigh(@RequestBody MmsRoll submit)
    {
        MmsRoll roll = rollService.submitWeigh(submit);
        Map<String, Object> data = new java.util.HashMap<>();
        data.put("rollCode", roll.getRollCode());
        data.put("judgeResult", roll.getJudgeResult());
        data.put("netWeight", roll.getNetWeight());
        data.put("deviation", roll.getJudgeDeviation());
        data.put("status", roll.getStatus());
        // 不合格返回判定详情，Agent 只负责展示
        data.put("stdSnapshot", roll.getStdSnapshot());
        return AjaxResult.success(data);
    }

    /** 合格卷申请打印授权：{rollCode} → {authNo, expireAt, tspl} */
    @PostMapping("/agent/print/authorize")
    public AjaxResult authorize(@RequestBody Map<String, String> body)
    {
        String rollCode = body.get("rollCode");
        if (StringUtils.isEmpty(rollCode))
        {
            return AjaxResult.error("缺少rollCode");
        }
        MmsRoll roll = rollService.authorizePrint(rollCode);
        Map<String, Object> data = new java.util.HashMap<>();
        data.put("rollCode", roll.getRollCode());
        data.put("authNo", roll.getPrintAuthNo());
        data.put("expireAt", DateUtils.parseDateToStr(DateUtils.YYYY_MM_DD_HH_MM_SS, roll.getAuthExpireAt()));
        data.put("tspl", roll.getLabelContent());
        return AjaxResult.success(data);
    }

    /** 打印回执核销（一次性）：{authNo, rollCode, result} */
    @PostMapping("/agent/print/receipt")
    public AjaxResult receipt(@RequestBody Map<String, String> body)
    {
        rollService.printReceipt(body.get("authNo"), body.get("rollCode"), body.get("result"));
        return AjaxResult.success("回执核销成功");
    }

    /** 断网恢复后批量补传称重记录（复用 weigh 幂等键，不重不漏） */
    @PostMapping("/agent/sync/offline")
    public AjaxResult syncOffline(@RequestBody java.util.List<MmsRoll> records)
    {
        int ok = 0;
        int skip = 0;
        StringBuilder errors = new StringBuilder();
        for (MmsRoll record : records)
        {
            try
            {
                rollService.submitWeigh(record);
                ok++;
            }
            catch (Exception e)
            {
                skip++;
                errors.append(record.getAgentSeq()).append(":").append(e.getMessage()).append("; ");
            }
        }
        Map<String, Object> data = new java.util.HashMap<>();
        data.put("accepted", ok);
        data.put("rejected", skip);
        data.put("errors", errors.toString());
        return AjaxResult.success(data);
    }

    /** 工位改选工单（活口：只限本机台已派工工单，跨机台不允许）；质量关键动作，写审计日志 */
    @PostMapping("/agent/task/select")
    public AjaxResult selectTask(@RequestBody Map<String, Object> body)
    {
        String deviceCode = (String) body.get("deviceCode");
        Object newOrderId = body.get("newWorkOrderId");
        Object oldOrderId = body.get("oldWorkOrderId");
        if (StringUtils.isEmpty(deviceCode) || newOrderId == null)
        {
            return AjaxResult.error("缺少deviceCode或newWorkOrderId");
        }
        MmsDevice device = deviceMapper.selectDeviceByCode(deviceCode);
        if (device == null)
        {
            return AjaxResult.error("称重工位不存在：" + deviceCode);
        }
        if (device.getResourceId() == null)
        {
            return AjaxResult.error("工位未绑定机台，不允许改选");
        }
        Long newWorkOrderId = Long.valueOf(String.valueOf(newOrderId));
        MmsDispatch check = new MmsDispatch();
        check.setResourceId(device.getResourceId());
        check.setWorkOrderId(newWorkOrderId);
        List<MmsDispatch> dispatches = dispatchMapper.selectDispatchList(check);
        // 已完成/已取消派工禁止带出改选
        boolean dispatched = dispatches != null && dispatches.stream()
                .anyMatch(d -> "0".equals(d.getStatus()) || "1".equals(d.getStatus()));
        if (!dispatched)
        {
            return AjaxResult.error("所选工单不属于本机台已派工工单，禁止改选");
        }
        // 审计：谁/何时/原工单→新工单
        MmsWorkOrderAuditLog logEntry = new MmsWorkOrderAuditLog();
        logEntry.setWorkOrderId(newWorkOrderId);
        logEntry.setAuditBy(SecurityUtils.getUsername());
        logEntry.setAuditAction("工位改选");
        logEntry.setAuditTime(DateUtils.getNowDate());
        logEntry.setAuditRemark("工位:" + deviceCode + " 原工单:" + (oldOrderId == null ? "-" : oldOrderId)
                + " → 新工单:" + newWorkOrderId);
        workOrderMapper.insertAuditLog(logEntry);
        return AjaxResult.success(rollService.getTask(deviceCode));
    }

    /** 工位屏今日看板：统计 + 今日卷列表（省一块独立大屏） */
    @GetMapping("/agent/today")
    public AjaxResult today(@RequestParam("deviceCode") String deviceCode)
    {
        return AjaxResult.success(rollService.boardDetail(deviceCode));
    }

    /** 心跳：回传工位在线状态与待办数量 */
    @GetMapping("/agent/heartbeat")
    public AjaxResult heartbeat(@RequestParam("deviceCode") String deviceCode)    {
        MmsDevice device = deviceMapper.selectDeviceByCode(deviceCode);
        if (device == null)
        {
            return AjaxResult.error("称重工位不存在：" + deviceCode);
        }
        MmsDevice update = new MmsDevice();
        update.setId(device.getId());
        update.setOnlineStatus("1");
        update.setLastHeartbeat(DateUtils.getNowDate());
        deviceMapper.updateDevice(update);

        Map<String, Object> data = new java.util.HashMap<>();
        data.put("deviceCode", deviceCode);
        data.put("serverTime", DateUtils.dateTimeNow(DateUtils.YYYY_MM_DD_HH_MM_SS));
        data.put("deviceName", device.getDeviceName());
        data.put("labelTemplateId", device.getLabelTemplateId());
        try
        {
            data.putAll(rollService.boardStats(deviceCode));
        }
        catch (Exception ignored)
        {
            // 心跳不因统计失败而失败
        }
        return AjaxResult.success(data);
    }
}
