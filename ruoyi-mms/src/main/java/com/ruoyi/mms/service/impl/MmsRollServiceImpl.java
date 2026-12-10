package com.ruoyi.mms.service.impl;



import java.math.BigDecimal;

import java.util.ArrayList;

import java.util.Date;

import java.util.HashMap;

import java.util.List;

import java.util.Map;

import org.slf4j.Logger;

import org.slf4j.LoggerFactory;

import org.springframework.beans.factory.annotation.Autowired;

import org.springframework.stereotype.Service;

import org.springframework.transaction.annotation.Transactional;

import com.ruoyi.common.exception.ServiceException;

import com.ruoyi.common.utils.DateUtils;

import com.ruoyi.common.utils.SecurityUtils;

import com.ruoyi.common.utils.StringUtils;

import com.ruoyi.common.utils.uuid.IdUtils;

import com.ruoyi.mk.service.IMkNumberRuleService;

import com.ruoyi.mms.domain.MmsDevice;

import com.ruoyi.mms.domain.MmsDispatch;

import com.ruoyi.mms.domain.MmsLabelTemplate;

import com.ruoyi.mms.domain.MmsRoll;

import com.ruoyi.mms.domain.MmsWorkOrder;

import com.ruoyi.mms.mapper.MmsDeviceMapper;

import com.ruoyi.mms.mapper.MmsDispatchMapper;

import com.ruoyi.mms.mapper.MmsLabelTemplateMapper;

import com.ruoyi.mms.mapper.MmsRollMapper;

import com.ruoyi.mms.service.IMmsGenealogySyncService;

import com.ruoyi.mms.service.IMmsRollService;

import com.ruoyi.qms.domain.QmsInspItem;

import com.ruoyi.qms.domain.QmsInspTask;

import com.ruoyi.qms.domain.QmsInspectStd;

import com.ruoyi.qms.domain.QmsNcr;

import com.ruoyi.qms.mapper.QmsInspItemMapper;

import com.ruoyi.qms.mapper.QmsInspTaskMapper;

import com.ruoyi.qms.mapper.QmsInspectStdMapper;

import com.ruoyi.qms.mapper.QmsNcrMapper;

import com.ruoyi.qms.service.IQmsNcrService;



/**

 * 称重打标-卷级判定 Service实现

 *

 * 判定规则：deviation = net - targetVal；

 *   净重∈[valMin,valMax]（内控）→ 合格(1)；

 *   在[gbValMin,gbValMax]（国标）内但超内控 → 2（待复检/让步）；

 *   否则 → 3（不合格，禁打）。

 * 判定时数值快照进 std_snapshot，防止事后改标准影响历史判定。

 *

 * @author ruoyi

 */

@Service

public class MmsRollServiceImpl implements IMmsRollService

{

    private static final Logger log = LoggerFactory.getLogger(MmsRollServiceImpl.class);



    /** 称重判定标准类别 */

    public static final String STD_CATEGORY_WEIGHT = "WEIGHT";

    /** 默认标签模板编码 */

    public static final String DEFAULT_TPL_CODE = "ZBSL_CERT";

    /** 授权有效期（分钟） */

    public static final int AUTH_EXPIRE_MINUTES = 5;



    @Autowired

    private MmsRollMapper rollMapper;



    @Autowired

    private MmsDeviceMapper deviceMapper;



    @Autowired

    private MmsDispatchMapper dispatchMapper;



    @Autowired

    private MmsLabelTemplateMapper templateMapper;



    @Autowired

    private QmsInspectStdMapper inspectStdMapper;





    @Autowired

    private QmsInspTaskMapper inspTaskMapper;



    @Autowired

    private QmsInspItemMapper inspItemMapper;



    @Autowired

    private IMkNumberRuleService mkNumberRuleService;



    @Autowired

    private IMmsGenealogySyncService genealogySyncService;



    @Autowired

    private com.ruoyi.mms.service.IMmsWorkOrderService workOrderService;



    @Autowired

    private IQmsNcrService ncrService;



    @Autowired

    private QmsNcrMapper inspNcrMapper;



    // ==================== 称重任务 ====================



    @Override

    public Map<String, Object> getTask(String deviceCode)

    {

        MmsDevice device = requireDevice(deviceCode);

        if (device.getResourceId() == null)

        {

            throw new ServiceException("工位[" + deviceCode + "]未绑定产能单元/机台，请先在设备档案配置 resource_id");

        }

        // 本机台"进行中"派工单 → 工单+产品+规格+标称净重+公差（零选择只确认）

        MmsDispatch query = new MmsDispatch();

        query.setResourceId(device.getResourceId());

        query.setStatus("1");

        List<MmsDispatch> dispatches = dispatchMapper.selectDispatchList(query);



        List<Map<String, Object>> tasks = new ArrayList<>();

        for (MmsDispatch dispatch : dispatches)

        {

            MmsWorkOrder wo = null;

            if (dispatch.getWorkOrderId() != null)

            {

                wo = workOrderService.selectWorkOrderById(dispatch.getWorkOrderId());

            }

            if (wo == null)

            {

                continue;

            }

            Map<String, Object> task = new HashMap<>();

            task.put("workOrderId", wo.getWorkOrderId());

            task.put("workOrderNo", wo.getWorkOrderNo());

            task.put("productId", wo.getProductId());

            task.put("productName", wo.getProductName());

            task.put("specModel", wo.getSpecModel());

            task.put("machineNo", wo.getResourceName());

            fillStdInfo(task, wo.getProductId());

            // 物料名称：工单产品名优先，回退物料档案；规格：工单为空时回退物料档案规格
            if (StringUtils.isEmpty((String) task.get("materialName")))
                task.put("materialName", wo.getProductName());
            if (StringUtils.isEmpty((String) task.get("specModel")) && task.get("materialSpec") != null)
                task.put("specModel", task.get("materialSpec"));

            // 卷进度：已称卷数（不含作废）+ 工单计划数量（工位屏进度显示/超计划提醒）
            task.put("rolledQty", rollMapper.selectRolledCount(wo.getWorkOrderId()));
            task.put("planQty", wo.getPlanQty());

            // 标签模板名称：工位绑定模板优先，回退默认模板
            try
            {
                if (device.getLabelTemplateId() != null)
                {
                    var tpl = templateMapper.selectTemplateById(device.getLabelTemplateId());
                    if (tpl != null) task.put("labelTemplateName", tpl.getTemplateName() + " v" + tpl.getVersion());
                }
                if (!task.containsKey("labelTemplateName"))
                {
                    var def = templateMapper.selectLatestByCode("ZBSL_CERT");
                    if (def != null) task.put("labelTemplateName", def.getTemplateName());
                }
            }
            catch (Exception ex) { log.error("标签模板名称下发失败: " + ex.getMessage(), ex); }

            tasks.add(task);

        }

        Map<String, Object> result = new HashMap<>();

        result.put("deviceCode", deviceCode);

        result.put("deviceName", device.getDeviceName());

        result.put("single", tasks.size() == 1);

        result.put("tasks", tasks);

        return result;

    }



    private void fillStdInfo(Map<String, Object> task, Long productId)

    {

        // 皮重/参考长度：物料档案优先（客户无产品管理模块，主数据在 wms_material），产品档案兜底（方案 §4.1）

        Map<String, Object> tareInfo = rollMapper.selectMaterialTare(productId);
        if (tareInfo != null)
        {
            task.put("tareWeight", tareInfo.get("tareWeight"));
            task.put("nominalLength", tareInfo.get("nominalLength"));
            task.put("materialName", tareInfo.get("materialName"));
            task.put("materialSpec", tareInfo.get("specModel"));
        }
        QmsInspectStd std = inspectStdMapper.selectWeighStdByMaterial(

                Map.of("materialId", productId, "stdCategory", STD_CATEGORY_WEIGHT));

        if (std != null)

        {

            task.put("targetVal", std.getTargetVal());

            task.put("valMin", std.getValMin());

            task.put("valMax", std.getValMax());

            task.put("gbValMin", std.getGbValMin());

            task.put("gbValMax", std.getGbValMax());

            task.put("unit", std.getUnit());

            task.put("standardId", std.getStdId());

        }

    }



    // ==================== 称重提交与判定 ====================



    @Override

    @Transactional(rollbackFor = Exception.class)

    public MmsRoll submitWeigh(MmsRoll submit)

    {

        if (submit.getWorkOrderId() == null || StringUtils.isEmpty(submit.getAgentSeq()))

        {

            throw new ServiceException("称重提交缺少工单id或agentSeq");

        }

        if (submit.getGrossWeight() == null || submit.getGrossWeight().compareTo(BigDecimal.ZERO) <= 0)

        {

            throw new ServiceException("毛重必须大于0，动态重量一律不上传不判定");

        }

        MmsDevice device = requireDeviceByCodeOrId(submit.getDeviceCode(), submit.getDeviceId());



        // 幂等：同一工单+同秤+同一agentSeq 重复提交返回首次结果

        Map<String, Object> idemKey = new HashMap<>();

        idemKey.put("workOrderId", submit.getWorkOrderId());

        idemKey.put("deviceId", device.getId());

        idemKey.put("agentSeq", submit.getAgentSeq());

        MmsRoll existed = rollMapper.selectRollByIdemKey(idemKey);

        if (existed != null)

        {

            return existed;

        }



        MmsWorkOrder wo = workOrderService.selectWorkOrderById(submit.getWorkOrderId());

        if (wo == null)

        {

            throw new ServiceException("工单不存在：" + submit.getWorkOrderId());

        }



        // 取标准：按工单物料自动带出（物料专属优先，回退通用）

        QmsInspectStd std = inspectStdMapper.selectWeighStdByMaterial(

                Map.of("materialId", wo.getProductId(), "stdCategory", STD_CATEGORY_WEIGHT));

        if (std == null || std.getTargetVal() == null)

        {

            throw new ServiceException("产品[" + wo.getProductName() + "]未配置重量判定标准，禁止称重放行");

        }



        // 皮重：提交优先，回退产品档案默认皮重

        BigDecimal tare = submit.getTareWeight() != null ? submit.getTareWeight() : BigDecimal.ZERO;

        BigDecimal net = submit.getGrossWeight().subtract(tare);

        BigDecimal deviation = net.subtract(std.getTargetVal());



        // 三档判定

        String judgeResult;

        boolean inCtl = inRange(net, std.getValMin(), std.getValMax());

        boolean inGb = inRange(net,

                std.getGbValMin() != null ? std.getGbValMin() : std.getValMin(),

                std.getGbValMax() != null ? std.getGbValMax() : std.getValMax());

        if (inCtl) { judgeResult = "1"; }

        else if (inGb) { judgeResult = "2"; }

        else { judgeResult = "3"; }



        // 组卷

        MmsRoll roll = new MmsRoll();

        roll.setRollCode(mkNumberRuleService.generateNumber("mms_roll_code"));

        roll.setWorkOrderId(wo.getWorkOrderId());

        roll.setAgentSeq(submit.getAgentSeq());

        roll.setBatchNo(submit.getBatchNo());

        roll.setDeviceId(device.getId());

        roll.setMachineNo(StringUtils.isNotEmpty(wo.getResourceName()) ? wo.getResourceName() : device.getDeviceName());

        roll.setShiftNo(submit.getShiftNo());

        roll.setOperator(StringUtils.isNotEmpty(submit.getOperator()) ? submit.getOperator() : currentUsername());

        roll.setNominalLength(submit.getNominalLength());

        roll.setGrossWeight(submit.getGrossWeight());

        roll.setTareWeight(tare);

        roll.setNetWeight(net);

        roll.setWeightSource(StringUtils.isNotEmpty(submit.getWeightSource()) ? submit.getWeightSource() : "1");

        roll.setScaleNo(submit.getScaleNo());

        roll.setWeighedTime(submit.getWeighedTime() != null ? submit.getWeighedTime() : DateUtils.getNowDate());

        roll.setStandardId(std.getStdId());

        roll.setStdSnapshot(buildSnapshot(std, tare));

        roll.setJudgeResult(judgeResult);

        roll.setJudgeDeviation(deviation);

        roll.setJudgeTime(DateUtils.getNowDate());

        roll.setPrintStatus("0");

        roll.setPrintCount(0);

        roll.setStatus("2");

        roll.setCreateBy(currentUsername());

        roll.setDelFlag("0");

        rollMapper.insertRoll(roll);



        // QMS 联动：一张工单建一个 FQC 任务（幂等），每卷一条 insp_item

        Long taskId = ensureFqcTask(wo);

        int seq = countRolls(wo.getWorkOrderId());

        QmsInspItem item = new QmsInspItem();

        item.setTaskId(taskId);

        item.setStdId(std.getStdId());

        item.setStdName(std.getStdName());

        item.setSampleSeq(seq);

        item.setMeasuredVal(net.stripTrailingZeros().toPlainString());

        item.setItemResult("1".equals(judgeResult) ? "1" : ("2".equals(judgeResult) ? "2" : "0"));

        inspItemMapper.insertInspItem(item);



        // 谱系：weigh / judge 事件（sourceNo=卷码，幂等，失败不阻断）

        genealogySyncService.syncWeigh(roll.getRollCode(), wo.getWorkOrderNo(), submit.getGrossWeight(), roll.getWeighedTime(), roll.getOperator());

        genealogySyncService.syncJudge(roll.getRollCode(), wo.getWorkOrderNo(), judgeResult, net, deviation, roll.getJudgeTime());

        return roll;

    }



    private boolean inRange(BigDecimal val, BigDecimal min, BigDecimal max)

    {

        if (val == null)

        {

            return false;

        }

        boolean ok = true;

        if (min != null && val.compareTo(min) < 0) { ok = false; }

        if (ok && max != null && val.compareTo(max) > 0) { ok = false; }

        return ok;

    }



    /** 获取当前操作者：OpenAPI（@Anonymous）上下文无登录态时兜底为 openapi，避免称重链路 401 */

    private String currentUsername()

    {

        try

        {

            return SecurityUtils.getUsername();

        }

        catch (Exception e)

        {

            return "openapi";

        }

    }



    private String buildSnapshot(QmsInspectStd std, BigDecimal tare)

    {

        return "标称:" + std.getTargetVal() + ";内控:[" + std.getValMin() + "," + std.getValMax() + "]"

                + ";国标:[" + std.getGbValMin() + "," + std.getGbValMax() + "];皮重:" + tare;

    }



    private Long ensureFqcTask(MmsWorkOrder wo)

    {

        // 幂等键：sourceNo(工单号)+taskType(FQC)

        QmsInspTask query = new QmsInspTask();

        query.setSourceNo(wo.getWorkOrderNo());

        query.setTaskType("FQC");

        List<QmsInspTask> tasks = inspTaskMapper.selectInspTaskList(query);

        if (tasks != null && !tasks.isEmpty())

        {

            return tasks.get(0).getTaskId();

        }

        QmsInspTask task = new QmsInspTask();

        task.setTaskType("FQC");

        task.setSourceType("production");

        task.setSourceNo(wo.getWorkOrderNo());

        task.setMaterialId(wo.getProductId());

        task.setMaterialCode(wo.getProductCode());

        task.setMaterialName(wo.getProductName());

        task.setInspectQty(wo.getPlanQty());

        task.setTaskStatus("0");

        task.setStatus("0");

        task.setDelFlag("0");

        task.setCreateBy(currentUsername());

        Map<String, String> params = new HashMap<>();

        params.put("taskType", "FQC");

        params.put("sourceType", "production");

        task.setTaskNo(mkNumberRuleService.generateNumber("qms_insp_task", params));

        inspTaskMapper.insertInspTask(task);

        return task.getTaskId();

    }



    private int countRolls(Long workOrderId)

    {

        return rollMapper.selectRollsByWorkOrderId(workOrderId).size();

    }



    // ==================== 打印授权与回执 ====================



    @Override

    @Transactional(rollbackFor = Exception.class)

    public MmsRoll authorizePrint(String rollCode)

    {

        MmsRoll roll = rollMapper.selectRollByCode(rollCode);

        if (roll == null)

        {

            throw new ServiceException("卷不存在：" + rollCode);

        }

        checkPrintable(roll);

        return signAuth(roll, "0".equals(roll.getPrintStatus()) ? "1" : "3");

    }



    /** 合格(1) 或 超内控在国标内(2)且已让步/复检通过 才允许授权 */

    private void checkPrintable(MmsRoll roll)

    {

        String judge = roll.getJudgeResult();

        boolean pass = "1".equals(judge)

                || ("2".equals(judge) && ("2".equals(roll.getDisposeType()) || "5".equals(roll.getDisposeType())));

        if (!pass)

        {

            throw new ServiceException("卷[" + rollCode(roll) + "]未通过判定或未处置放行，全链路禁打");

        }

        if ("9".equals(roll.getStatus()) || "4".equals(roll.getDisposeType()))

        {

            throw new ServiceException("卷[" + rollCode(roll) + "]已作废或已报废，禁止打印");

        }

    }



    private String rollCode(MmsRoll roll)

    {

        return roll != null ? roll.getRollCode() : "";

    }



    private MmsRoll signAuth(MmsRoll roll, String printStatus)

    {

        Date now = DateUtils.getNowDate();

        String authNo = "AUTH" + DateUtils.dateTimeNow("yyyyMMddHHmmss") + IdUtils.fastSimpleUUID().substring(0, 8).toUpperCase();

        Date expire = new Date(now.getTime() + AUTH_EXPIRE_MINUTES * 60L * 1000L);

        MmsRoll update = new MmsRoll();

        update.setId(roll.getId());

        update.setStatus("2");

        update.setPrintStatus(printStatus);

        update.setPrintAuthNo(authNo);

        update.setAuthExpireAt(expire);

        update.setUpdateBy(currentUsername());

        rollMapper.updateRoll(update);



        MmsDevice device = roll.getDeviceId() != null ? deviceMapper.selectDeviceById(roll.getDeviceId()) : null;

        MmsLabelTemplate tpl = resolveTemplate(roll, device);

        MmsRoll result = rollMapper.selectRollById(roll.getId());

        result.setLabelContent(renderLabel(tpl, result, device));

        return result;

    }



    private MmsLabelTemplate resolveTemplate(MmsRoll roll, MmsDevice device)

    {

        if (roll.getLabelTemplateId() != null)

        {

            MmsLabelTemplate tpl = templateMapper.selectTemplateById(roll.getLabelTemplateId());

            if (tpl != null) { return tpl; }

        }

        if (device != null && device.getLabelTemplateId() != null)

        {

            MmsLabelTemplate tpl = templateMapper.selectTemplateById(device.getLabelTemplateId());

            if (tpl != null) { return tpl; }

        }

        MmsLabelTemplate tpl = templateMapper.selectLatestByCode(DEFAULT_TPL_CODE);

        if (tpl == null)

        {

            throw new ServiceException("未配置标签模板（默认编码 " + DEFAULT_TPL_CODE + "），请先在标签模板管理中配置");

        }

        return tpl;

    }



    /** 模板变量替换：${spec} ${nominalW} ${netW} ${len} ${machine} ${shift} ${qc} ${date} ${rollCode} ${std} */

    private String renderLabel(MmsLabelTemplate tpl, MmsRoll roll, MmsDevice device)

    {

        if (tpl == null || StringUtils.isEmpty(tpl.getContent()))

        {

            throw new ServiceException("标签模板内容为空");

        }

        Map<String, String> vars = new HashMap<>();

        vars.put("rollCode", roll.getRollCode());

        // 规格：优先产品档案规格型号，回退工单号

        String spec = "";

        if (roll.getWorkOrderId() != null)

        {

            MmsWorkOrder wo = workOrderService.selectWorkOrderById(roll.getWorkOrderId());

            if (wo != null && StringUtils.isNotEmpty(wo.getSpecModel()))

            {

                spec = wo.getSpecModel();

            }

        }

        if (StringUtils.isEmpty(spec) && roll.getWorkOrderNo() != null)

        {

            spec = roll.getWorkOrderNo();

        }

        vars.put("spec", spec);

        // 类别：预留变量（默认空，后续可从产品类别带出），避免模板变量残留

        vars.put("class", "");

        vars.put("nominalW", extractSnapshot(roll.getStdSnapshot(), "标称"));

        vars.put("netW", roll.getNetWeight() != null ? roll.getNetWeight().stripTrailingZeros().toPlainString() : "");

        vars.put("len", roll.getNominalLength() != null ? roll.getNominalLength().stripTrailingZeros().toPlainString() : "");

        vars.put("machine", roll.getMachineNo() != null ? roll.getMachineNo() : (device != null ? device.getDeviceName() : ""));

        vars.put("shift", roll.getShiftNo() != null ? roll.getShiftNo() : "");

        vars.put("qc", roll.getOperator() != null ? roll.getOperator() : "");

        vars.put("date", DateUtils.parseDateToStr("yyyy-MM-dd", roll.getWeighedTime() != null ? roll.getWeighedTime() : DateUtils.getNowDate()));

        vars.put("std", "GB13735-2017");

        String content = tpl.getContent();

        for (Map.Entry<String, String> entry : vars.entrySet())

        {

            content = content.replace("${" + entry.getKey() + "}", entry.getValue() != null ? entry.getValue() : "");

        }

        return content;

    }



    private String extractSnapshot(String snapshot, String key)

    {

        if (StringUtils.isEmpty(snapshot)) { return ""; }

        int start = snapshot.indexOf(key + ":");

        if (start < 0) { return ""; }

        start += key.length() + 1;

        int end = snapshot.indexOf(';', start);

        return end > start ? snapshot.substring(start, end) : snapshot.substring(start);

    }



    @Override

    @Transactional(rollbackFor = Exception.class)

    public int printReceipt(String authNo, String rollCode, String result)

    {

        if (StringUtils.isEmpty(authNo))

        {

            throw new ServiceException("回执缺少授权号");

        }

        MmsRoll roll = rollMapper.selectRollByAuthNo(authNo);

        if (roll == null || !roll.getRollCode().equals(rollCode))

        {

            throw new ServiceException("授权号无效或与卷码不匹配（重放/篡改将被拒绝）");

        }

        if (!"1".equals(roll.getPrintStatus()) && !"3".equals(roll.getPrintStatus()))

        {

            throw new ServiceException("授权号已核销，禁止重复回执");

        }

        if (roll.getAuthExpireAt() != null && roll.getAuthExpireAt().before(DateUtils.getNowDate()))

        {

            throw new ServiceException("授权号已过期（有效期" + AUTH_EXPIRE_MINUTES + "分钟），请重新申请授权");

        }

        MmsRoll update = new MmsRoll();

        update.setId(roll.getId());

        update.setUpdateBy(currentUsername());

        if ("0".equals(result) || "success".equalsIgnoreCase(result))

        {

            update.setPrintStatus("2");

            update.setPrintCount(roll.getPrintCount() == null ? 1 : roll.getPrintCount() + 1);

            update.setPrintTime(DateUtils.getNowDate());

            update.setStatus("3");

            rollMapper.updateRoll(update);

            genealogySyncService.syncPrint(roll.getRollCode(), roll.getWorkOrderNo(), "success", DateUtils.getNowDate());

        }

        else

        {

            // 打印失败：授权作废，允许重新申请

            update.setPrintStatus("0");

            update.setPrintAuthNo("");

            update.setAuthExpireAt(null);

            rollMapper.updateRoll(update);

            genealogySyncService.syncPrint(roll.getRollCode(), roll.getWorkOrderNo(), "fail:" + result, DateUtils.getNowDate());

        }

        return 1;

    }



    @Override

    @Transactional(rollbackFor = Exception.class)

    public MmsRoll reprint(String rollCode, String operName)

    {

        MmsRoll roll = rollMapper.selectRollByCode(rollCode);

        if (roll == null)

        {

            throw new ServiceException("卷不存在：" + rollCode);

        }

        checkPrintable(roll);

        if (!"2".equals(roll.getPrintStatus()) && !"3".equals(roll.getPrintStatus()))

        {

            throw new ServiceException("卷[" + rollCode + "]尚未打印，无需补打");

        }

        return signAuth(roll, "3");

    }



    // ==================== 作废与处置 ====================



    @Override

    @Transactional(rollbackFor = Exception.class)

    public int voidRoll(Long id, String reason, String operName)

    {

        MmsRoll roll = rollMapper.selectRollById(id);

        if (roll == null)

        {

            throw new ServiceException("卷不存在");

        }

        if ("4".equals(roll.getStatus()))

        {

            throw new ServiceException("卷已入库，需先退库再作废");

        }

        MmsRoll update = new MmsRoll();

        update.setId(id);

        update.setStatus("9");

        update.setPrintStatus("4");

        update.setPrintAuthNo("");

        update.setAuthExpireAt(null);

        update.setUpdateBy(StringUtils.isNotEmpty(operName) ? operName : SecurityUtils.getUsername());

        update.setRemark("作废原因：" + (StringUtils.isNotEmpty(reason) ? reason : "未填写"));

        return rollMapper.updateRoll(update);

    }



    @Override

    @Transactional(rollbackFor = Exception.class)

    public int dispose(MmsRoll roll)

    {

        if (roll.getId() == null || StringUtils.isEmpty(roll.getDisposeType()))

        {

            throw new ServiceException("处置参数不完整");

        }

        MmsRoll existing = rollMapper.selectRollById(roll.getId());

        if (existing == null)

        {

            throw new ServiceException("卷不存在");

        }

        if (!"2".equals(existing.getJudgeResult()) && !"3".equals(existing.getJudgeResult()))

        {

            throw new ServiceException("仅判定为[超内控在国标内/不合格]的卷需要处置");

        }

        MmsRoll update = new MmsRoll();

        update.setId(roll.getId());

        update.setDisposeType(roll.getDisposeType());

        update.setDisposeBy(StringUtils.isNotEmpty(roll.getDisposeBy()) ? roll.getDisposeBy() : SecurityUtils.getUsername());

        update.setDisposeTime(DateUtils.getNowDate());

        update.setUpdateBy(SecurityUtils.getUsername());

        update.setRemark(roll.getRemark());

        // 复检通过(5) → 判定改合格；让步接收(2)保持2档但放行打印；返工(3)/报废(4)锁死禁打

        if ("5".equals(roll.getDisposeType()))

        {

            update.setJudgeResult("1");

        }

        int rows = rollMapper.updateRoll(update);

        // QMS 联动：不合格卷处置自动建 NCR（幂等：sourceNo=卷码 已建不重复），方案 §4.1 红线

        if ("2".equals(existing.getJudgeResult()) || "3".equals(existing.getJudgeResult()))

        {

            linkNcr(existing, roll.getDisposeType());

        }

        return rows;

    }



    /**

     * 不合格处置 → 联动 qms_ncr：让步接收→disposition 5、返工→3、报废→4；复检通过不建单。

     * NCR 失败不阻断处置主流程（留痕在 mms_roll，可事后补录）。

     */

    private void linkNcr(MmsRoll existing, String disposeType)

    {

        try

        {

            // 处置方式映射 qms_disposition 字典（1退货 2挑选 3返工 4报废 5让步接收）

            String disposition;

            switch (disposeType)

            {

                case "2": disposition = "5"; break;

                case "3": disposition = "3"; break;

                case "4": disposition = "4"; break;

                default: return; // 复检通过/未知类型不建单

            }

            QmsNcr query = new QmsNcr();

            query.setSourceNo(existing.getRollCode());

            List<QmsNcr> existed = inspNcrMapper.selectNcrList(query);

            if (existed != null && !existed.isEmpty())

            {

                // 已建单：仅同步处置方式

                QmsNcr upd = new QmsNcr();

                upd.setNcrId(existed.get(0).getNcrId());

                upd.setDisposition(disposition);

                upd.setUpdateBy(SecurityUtils.getUsername());

                inspNcrMapper.updateNcr(upd);

                return;

            }

            MmsWorkOrder wo = existing.getWorkOrderId() != null

                    ? workOrderService.selectWorkOrderById(existing.getWorkOrderId()) : null;

            QmsNcr ncr = new QmsNcr();

            ncr.setSourceType("weigh");

            ncr.setSourceId(existing.getId());

            ncr.setSourceNo(existing.getRollCode());

            ncr.setMaterialId(wo != null ? wo.getProductId() : null);

            ncr.setMaterialCode(wo != null ? wo.getProductCode() : null);

            ncr.setMaterialName(wo != null ? wo.getProductName() : null);

            ncr.setBatchNo(existing.getBatchNo());

            ncr.setDefectQty(BigDecimal.ONE);

            ncr.setDefectLevel("3".equals(existing.getJudgeResult()) ? "严重" : "一般");

            ncr.setDefectDesc("称重判定异常：判定结果=" + existing.getJudgeResult()

                    + "，净重=" + existing.getNetWeight() + "kg，偏差=" + existing.getJudgeDeviation()

                    + "kg，标准快照[" + existing.getStdSnapshot() + "]，处置方式=" + disposeType);

            ncr.setDisposition(disposition);

            ncr.setDiscovererName(StringUtils.isNotEmpty(existing.getOperator()) ? existing.getOperator() : SecurityUtils.getUsername());

            ncr.setCreateBy(SecurityUtils.getUsername());

            ncrService.insertNcr(ncr);

        }

        catch (Exception e)

        {

            log.error("不合格处置联动NCR失败（不阻断处置主流程）：卷 {}，原因：{}", existing.getRollCode(), e.getMessage(), e);

        }

    }



    // ==================== 完工入库校验 ====================



    @Override

    public Map<String, Object> validateForFinishReceipt(Long workOrderId)

    {

        List<MmsRoll> rolls = rollMapper.selectRollsByWorkOrderId(workOrderId);

        Map<String, Object> summary = new HashMap<>();

        if (rolls == null || rolls.isEmpty())

        {

            // 该工单未启用称重打标（无卷记录），不拦截，保持向后兼容

            summary.put("rollQty", 0);

            summary.put("actualNetWeight", BigDecimal.ZERO);

            return summary;

        }

        for (MmsRoll roll : rolls)

        {

            String judge = roll.getJudgeResult();

            boolean pass = "1".equals(judge)

                    || ("2".equals(judge) && ("2".equals(roll.getDisposeType()) || "5".equals(roll.getDisposeType())));

            boolean printed = "2".equals(roll.getPrintStatus()) || "3".equals(roll.getPrintStatus());

            if (!("3".equals(roll.getStatus()) || "4".equals(roll.getStatus())) || !pass || !printed)

            {

                throw new ServiceException("工单存在未完成卷[" + roll.getRollCode() + "]（判定：" + judge

                        + "，打印状态：" + roll.getPrintStatus() + "），不允许确认入库");

            }

        }

        Map<String, Object> stat = rollMapper.summarizeByWorkOrderId(workOrderId);

        summary.put("rollQty", stat != null ? stat.get("rollQty") : rolls.size());

        summary.put("actualNetWeight", stat != null ? stat.get("actualNetWeight") : BigDecimal.ZERO);

        return summary;

    }



    // ==================== 查询与大屏 ====================



    @Override

    public List<MmsRoll> selectRollList(MmsRoll roll)

    {

        return rollMapper.selectRollList(roll);

    }



    @Override

    public MmsRoll selectRollByCode(String rollCode)

    {

        return rollMapper.selectRollByCode(rollCode);

    }



    @Override

    public Map<String, Object> boardStats(String deviceCode)

    {

        Map<String, Object> board = new HashMap<>();

        MmsRoll query = new MmsRoll();

        query.getParams().put("beginTime", DateUtils.parseDateToStr("yyyy-MM-dd", DateUtils.getNowDate()));

        query.getParams().put("endTime", DateUtils.parseDateToStr("yyyy-MM-dd", DateUtils.getNowDate()));

        if (StringUtils.isNotEmpty(deviceCode))

        {

            query.setDeviceCode(deviceCode);

        }

        List<MmsRoll> today = rollMapper.selectRollList(query);

        int weighed = today.size();

        int qualified = 0;

        int warn = 0;

        int reject = 0;

        for (MmsRoll roll : today)

        {

            if ("1".equals(roll.getJudgeResult())) { qualified++; }

            else if ("2".equals(roll.getJudgeResult())) { warn++; }

            else if ("3".equals(roll.getJudgeResult())) { reject++; }

        }

        board.put("weighed", weighed);

        board.put("qualified", qualified);

        board.put("warn", warn);

        board.put("reject", reject);

        board.put("qualifiedRate", weighed > 0 ? BigDecimal.valueOf(qualified * 100L / weighed) : BigDecimal.ZERO);
        return board;
    }

    /** 工位屏今日看板：统计 + 今日卷列表（前 20 条） */
    public Map<String, Object> boardDetail(String deviceCode)
    {
        Map<String, Object> result = boardStats(deviceCode);
        MmsRoll query = new MmsRoll();
        query.getParams().put("beginTime", DateUtils.parseDateToStr("yyyy-MM-dd", DateUtils.getNowDate()));
        query.getParams().put("endTime", DateUtils.parseDateToStr("yyyy-MM-dd", DateUtils.getNowDate()));
        if (StringUtils.isNotEmpty(deviceCode))
        {
            query.setDeviceCode(deviceCode);
        }
        List<MmsRoll> today = rollMapper.selectRollList(query);
        List<Map<String, Object>> rolls = new ArrayList<>();
        int n = 0;
        for (MmsRoll r : today)
        {
            if (n++ >= 20) break;
            Map<String, Object> item = new HashMap<>();
            item.put("rollCode", r.getRollCode());
            item.put("machineNo", r.getMachineNo());
            item.put("netWeight", r.getNetWeight());
            item.put("judgeResult", r.getJudgeResult());
            item.put("printStatus", r.getPrintStatus());
            item.put("weighedTime", DateUtils.parseDateToStr("yyyy-MM-dd HH:mm:ss",
                    r.getWeighedTime() != null ? r.getWeighedTime() : DateUtils.getNowDate()));
            rolls.add(item);
        }
        result.put("rolls", rolls);
        return result;
    }




    // ==================== 内部工具 ====================



    private MmsDevice requireDevice(String deviceCode)

    {

        MmsDevice device = deviceMapper.selectDeviceByCode(deviceCode);

        if (device == null)

        {

            throw new ServiceException("称重工位不存在：" + deviceCode);

        }

        return device;

    }



    private MmsDevice requireDeviceByCodeOrId(String deviceCode, Long deviceId)

    {

        if (StringUtils.isNotEmpty(deviceCode))

        {

            return requireDevice(deviceCode);

        }

        if (deviceId != null)

        {

            MmsDevice device = deviceMapper.selectDeviceById(deviceId);

            if (device != null) { return device; }

        }

        throw new ServiceException("称重提交缺少有效工位信息");

    }

}

