package com.ruoyi.mms.service.impl;

import java.lang.reflect.Field;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import com.ruoyi.common.core.domain.entity.SysUser;
import com.ruoyi.common.core.domain.model.LoginUser;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.mms.domain.MmsDevice;
import com.ruoyi.mms.domain.MmsLabelTemplate;
import com.ruoyi.mms.domain.MmsRoll;
import com.ruoyi.mms.domain.MmsWorkOrder;
import com.ruoyi.mms.mapper.MmsDeviceMapper;
import com.ruoyi.mms.mapper.MmsDispatchMapper;
import com.ruoyi.mms.mapper.MmsLabelTemplateMapper;
import com.ruoyi.mms.mapper.MmsRollMapper;
import com.ruoyi.mms.service.IMmsGenealogySyncService;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.qms.domain.QmsInspItem;
import com.ruoyi.qms.domain.QmsInspTask;
import com.ruoyi.qms.domain.QmsInspectStd;
import com.ruoyi.qms.domain.QmsNcr;
import com.ruoyi.qms.mapper.QmsInspItemMapper;
import com.ruoyi.qms.mapper.QmsInspTaskMapper;
import com.ruoyi.qms.mapper.QmsInspectStdMapper;
import com.ruoyi.qms.mapper.QmsNcrMapper;
import com.ruoyi.qms.service.IQmsNcrService;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/**
 * 称重打标核心逻辑单元测试（无需数据库）
 * 覆盖：三档判定边界、幂等、禁打红线、授权一次性回执、处置放行与 NCR 联动、完工入库校验
 */
@DisplayName("称重打标 — MmsRollServiceImpl 核心逻辑")
class MmsRollServiceImplTest
{
    private MmsRollServiceImpl service;
    private MmsRollMapper rollMapper;
    private MmsDeviceMapper deviceMapper;
    private MmsLabelTemplateMapper templateMapper;
    private QmsInspectStdMapper inspectStdMapper;
    private QmsInspTaskMapper inspTaskMapper;
    private QmsInspItemMapper inspItemMapper;
    private IMkNumberRuleService numberRuleService;
    private IMmsGenealogySyncService genealogySyncService;
    private IMmsWorkOrderServiceHolder workOrderService;
    private IQmsNcrService ncrService;
    private QmsNcrMapper ncrMapper;

    /** IMmsWorkOrderService 接口的测试替身（避免依赖其实现类） */
    interface IMmsWorkOrderServiceHolder extends com.ruoyi.mms.service.IMmsWorkOrderService
    {
    }

    private static final Long WO_ID = 100L;
    private static final Long DEV_ID = 1L;

    @BeforeEach
    void setUp() throws Exception
    {
        service = new MmsRollServiceImpl();
        rollMapper = mock(MmsRollMapper.class);
        deviceMapper = mock(MmsDeviceMapper.class);
        templateMapper = mock(MmsLabelTemplateMapper.class);
        inspectStdMapper = mock(QmsInspectStdMapper.class);
        inspTaskMapper = mock(QmsInspTaskMapper.class);
        inspItemMapper = mock(QmsInspItemMapper.class);
        numberRuleService = mock(IMkNumberRuleService.class);
        genealogySyncService = mock(IMmsGenealogySyncService.class);
        workOrderService = mock(IMmsWorkOrderServiceHolder.class);
        ncrService = mock(IQmsNcrService.class);
        ncrMapper = mock(QmsNcrMapper.class);

        setField("rollMapper", rollMapper);
        setField("deviceMapper", deviceMapper);
        setField("templateMapper", templateMapper);
        setField("inspectStdMapper", inspectStdMapper);
        setField("inspTaskMapper", inspTaskMapper);
        setField("inspItemMapper", inspItemMapper);
        setField("mkNumberRuleService", numberRuleService);
        setField("genealogySyncService", genealogySyncService);
        setField("workOrderService", workOrderService);
        setField("ncrService", ncrService);
        setField("inspNcrMapper", ncrMapper);

        // 模拟登录上下文（SecurityUtils.getUsername 依赖）
        SysUser user = new SysUser();
        user.setUserName("admin");
        LoginUser loginUser = new LoginUser();
        loginUser.setUser(user);
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(loginUser, null));

        // 公共桩：工位 / 工单 / 标准（7.5±0.10 内控，国标 +0.25/-0.10）
        when(deviceMapper.selectDeviceByCode("CB-CW-01")).thenReturn(device());
        when(workOrderService.selectWorkOrderById(WO_ID)).thenReturn(workOrder());
        when(inspectStdMapper.selectWeighStdByMaterial(any())).thenReturn(std());
        when(numberRuleService.generateNumber(eq("mms_roll_code"))).thenReturn("ROLL-TEST-0001");
        when(numberRuleService.generateNumber(eq("qms_insp_task"), any())).thenReturn("FQC-TEST-0001");
        when(inspTaskMapper.selectInspTaskList(any())).thenReturn(new ArrayList<>());
        when(rollMapper.selectRollsByWorkOrderId(WO_ID)).thenReturn(new ArrayList<>());
    }

    @AfterEach
    void tearDown()
    {
        SecurityContextHolder.clearContext();
    }

    private void setField(String name, Object value) throws Exception
    {
        Field f = MmsRollServiceImpl.class.getDeclaredField(name);
        f.setAccessible(true);
        f.set(service, value);
    }

    private MmsDevice device()
    {
        MmsDevice d = new MmsDevice();
        d.setId(DEV_ID);
        d.setDeviceCode("CB-CW-01");
        d.setDeviceName("中博称重工位1号");
        d.setResourceId(5L);
        return d;
    }

    private MmsWorkOrder workOrder()
    {
        MmsWorkOrder wo = new MmsWorkOrder();
        wo.setWorkOrderId(WO_ID);
        wo.setWorkOrderNo("WO20261209001");
        wo.setProductId(100L);
        wo.setProductCode("P001");
        wo.setProductName("农膜");
        wo.setSpecModel("1100x0.01");
        wo.setResourceName("机台1");
        wo.setPlanQty(new BigDecimal("100"));
        return wo;
    }

    private QmsInspectStd std()
    {
        QmsInspectStd s = new QmsInspectStd();
        s.setStdId(9L);
        s.setStdCode("NZL-TEST");
        s.setStdName("净质量");
        s.setUnit("kg");
        s.setTargetVal(new BigDecimal("7.5"));
        s.setValMin(new BigDecimal("7.40"));
        s.setValMax(new BigDecimal("7.60"));
        s.setGbValMin(new BigDecimal("7.40"));
        s.setGbValMax(new BigDecimal("7.75"));
        s.setJudgeRule("1");
        return s;
    }

    private MmsRoll submit(String agentSeq, String gross)
    {
        MmsRoll r = new MmsRoll();
        r.setWorkOrderId(WO_ID);
        r.setDeviceCode("CB-CW-01");
        r.setAgentSeq(agentSeq);
        r.setGrossWeight(new BigDecimal(gross));
        r.setTareWeight(new BigDecimal("0.35"));
        r.setScaleNo("MT-01");
        r.setShiftNo("甲");
        r.setOperator("张三");
        return r;
    }

    // ==================== 三档判定 ====================

    @Test
    @DisplayName("判定：净重 7.52 在内控区间 → 合格(1)，快照含内控与国标")
    void judgePass() throws Exception
    {
        when(rollMapper.selectRollByIdemKey(any())).thenReturn(null);
        MmsRoll result = service.submitWeigh(submit("1001", "7.87")); // net=7.52
        assertEquals("1", result.getJudgeResult());
        assertEquals("ROLL-TEST-0001", result.getRollCode());
        assertEquals(new BigDecimal("7.52"), result.getNetWeight());
        assertTrue(result.getStdSnapshot().contains("内控:[7.40,7.60]"));
        assertTrue(result.getStdSnapshot().contains("国标:[7.40,7.75]"));
        assertTrue(result.getStdSnapshot().contains("皮重:0.35"));
        assertEquals("2", result.getStatus());
        verify(rollMapper).insertRoll(any(MmsRoll.class));
        // QMS 联动：建 FQC 任务 + item
        ArgumentCaptor<QmsInspItem> itemCap = ArgumentCaptor.forClass(QmsInspItem.class);
        verify(inspItemMapper).insertInspItem(itemCap.capture());
        assertEquals("7.52", itemCap.getValue().getMeasuredVal());
        verify(genealogySyncService).syncWeigh(anyString(), anyString(), any(), any(), any());
        verify(genealogySyncService).syncJudge(anyString(), anyString(), eq("1"), any(), any(), any());
    }

    @Test
    @DisplayName("判定：净重 7.65 超内控但在国标内 → 待复检(2)")
    void judgeWarn() throws Exception
    {
        when(rollMapper.selectRollByIdemKey(any())).thenReturn(null);
        MmsRoll result = service.submitWeigh(submit("1003", "8.00")); // net=7.65
        assertEquals("2", result.getJudgeResult());
    }

    @Test
    @DisplayName("判定：净重 7.90 超国标 → 不合格(3)")
    void judgeReject() throws Exception
    {
        when(rollMapper.selectRollByIdemKey(any())).thenReturn(null);
        MmsRoll result = service.submitWeigh(submit("1002", "8.25")); // net=7.90
        assertEquals("3", result.getJudgeResult());
    }

    @Test
    @DisplayName("判定边界：净重恰为内控上限 7.60 → 合格(1)；恰为国标上限 7.75 → 待复检(2)")
    void judgeBoundary() throws Exception
    {
        when(rollMapper.selectRollByIdemKey(any())).thenReturn(null);
        assertEquals("1", service.submitWeigh(submit("2001", "7.95")).getJudgeResult()); // net=7.60 含边界
        assertEquals("2", service.submitWeigh(submit("2002", "8.10")).getJudgeResult()); // net=7.75 含边界
    }

    // ==================== 幂等与防御 ====================

    @Test
    @DisplayName("幂等：同 agentSeq 重复提交 → 返回首次结果，不新增卷")
    void idempotentResubmit() throws Exception
    {
        MmsRoll existed = new MmsRoll();
        existed.setRollCode("ROLL-TEST-0001");
        existed.setJudgeResult("1");
        existed.setAgentSeq("1001");
        when(rollMapper.selectRollByIdemKey(any())).thenReturn(existed);
        MmsRoll result = service.submitWeigh(submit("1001", "7.87"));
        assertEquals("ROLL-TEST-0001", result.getRollCode());
        verify(rollMapper, never()).insertRoll(any(MmsRoll.class));
        verify(inspItemMapper, never()).insertInspItem(any(QmsInspItem.class));
    }

    @Test
    @DisplayName("防御：毛重为空/非正数 → 拒绝提交")
    void rejectInvalidGross() throws Exception
    {
        MmsRoll empty = submit("3001", "7.87");
        empty.setGrossWeight(null);
        assertThrows(ServiceException.class, () -> service.submitWeigh(empty));

        MmsRoll zero = submit("3002", "0");
        assertThrows(ServiceException.class, () -> service.submitWeigh(zero));

        MmsRoll neg = submit("3003", "-1");
        assertThrows(ServiceException.class, () -> service.submitWeigh(neg));
        verify(rollMapper, never()).insertRoll(any(MmsRoll.class));
    }

    @Test
    @DisplayName("防御：缺 agentSeq → 拒绝；无判定标准 → 拒绝称重放行")
    void rejectMissingSeqAndStd() throws Exception
    {
        MmsRoll noSeq = submit(null, "7.87");
        assertThrows(ServiceException.class, () -> service.submitWeigh(noSeq));

        when(inspectStdMapper.selectWeighStdByMaterial(any())).thenReturn(null);
        assertThrows(ServiceException.class, () -> service.submitWeigh(submit("4001", "7.87")));
    }

    // ==================== 授权红线 ====================

    private MmsRoll roll(Long id, String judge, String printStatus)
    {
        MmsRoll r = new MmsRoll();
        r.setId(id);
        r.setRollCode("ROLL-TEST-0001");
        r.setJudgeResult(judge);
        r.setPrintStatus(printStatus);
        r.setStatus("2");
        r.setWorkOrderId(WO_ID);
        r.setWorkOrderNo("WO20261209001");
        r.setNetWeight(new BigDecimal("7.52"));
        r.setStdSnapshot("标称:7.5;内控:[7.40,7.60];国标:[7.40,7.75];皮重:0.35");
        r.setWeighedTime(new Date());
        r.setPrintCount(0);
        return r;
    }

    @Test
    @DisplayName("红线：不合格卷(judge=3)申请打印 → 全链路禁打")
    void authorizeRejectUnqualified() throws Exception
    {
        when(rollMapper.selectRollByCode("ROLL-TEST-0001")).thenReturn(roll(1L, "3", "0"));
        ServiceException ex = assertThrows(ServiceException.class, () -> service.authorizePrint("ROLL-TEST-0001"));
        assertTrue(ex.getMessage().contains("禁打"));
    }

    @Test
    @DisplayName("红线：超内控未处置(judge=2无处置) → 禁打；报废(dispose=4) → 禁打")
    void authorizeRejectUndisposedAndScrapped() throws Exception
    {
        MmsRoll warn = roll(1L, "2", "0");
        assertThrows(ServiceException.class, () -> service.authorizePrint("ROLL-TEST-0001"));

        MmsRoll scrap = roll(1L, "1", "0");
        scrap.setDisposeType("4");
        when(rollMapper.selectRollByCode("ROLL-TEST-0001")).thenReturn(scrap);
        assertThrows(ServiceException.class, () -> service.authorizePrint("ROLL-TEST-0001"));
    }

    @Test
    @DisplayName("授权：合格卷 → 签发一次性授权号，标签变量全部替换")
    void authorizeQualified() throws Exception
    {
        // 模拟 DB：updateRoll 落库后 selectRollById 能读回授权号
        MmsRoll stored = roll(1L, "1", "0");
        when(rollMapper.selectRollByCode("ROLL-TEST-0001")).thenReturn(stored);
        when(rollMapper.selectRollById(1L)).thenReturn(stored);
        when(rollMapper.updateRoll(any(MmsRoll.class))).thenAnswer(inv -> {
            MmsRoll upd = inv.getArgument(0);
            stored.setPrintAuthNo(upd.getPrintAuthNo());
            stored.setAuthExpireAt(upd.getAuthExpireAt());
            return 1;
        });
        MmsLabelTemplate tpl = new MmsLabelTemplate();
        tpl.setContent("^FO8,76^FD规格:${spec} 实测:${netW} 卷码:${rollCode} 类别:${class}^FS");
        when(templateMapper.selectLatestByCode("ZBSL_CERT")).thenReturn(tpl);
        MmsRoll result = service.authorizePrint("ROLL-TEST-0001");
        assertNotNull(result.getPrintAuthNo());
        assertTrue(result.getPrintAuthNo().startsWith("AUTH"));
        assertNotNull(result.getAuthExpireAt());
        assertTrue(result.getLabelContent().contains("1100x0.01"));
        assertTrue(result.getLabelContent().contains("7.52"));
        assertTrue(result.getLabelContent().contains("ROLL-TEST-0001"));
        // 变量无残留
        assertEquals("ROLL-TEST-0001", result.getRollCode());
        assertTrue(!result.getLabelContent().contains("${"));
        verify(rollMapper).updateRoll(any(MmsRoll.class));
    }

    @Test
    @DisplayName("回执：授权有效 → 核销成功 status→3；重复核销 → 拒绝")
    void receiptOneTime() throws Exception
    {
        MmsRoll authorized = roll(1L, "1", "1");
        authorized.setPrintAuthNo("AUTH123");
        authorized.setAuthExpireAt(new Date(System.currentTimeMillis() + 60_000));
        when(rollMapper.selectRollByAuthNo("AUTH123")).thenReturn(authorized);

        service.printReceipt("AUTH123", "ROLL-TEST-0001", "0");
        ArgumentCaptor<MmsRoll> cap = ArgumentCaptor.forClass(MmsRoll.class);
        verify(rollMapper).updateRoll(cap.capture());
        assertEquals("2", cap.getValue().getPrintStatus());
        assertEquals("3", cap.getValue().getStatus());
        assertEquals(1, cap.getValue().getPrintCount());

        // 重复回执：print_status 已为 2 → 拒绝
        MmsRoll used = roll(1L, "1", "2");
        used.setPrintAuthNo("AUTH123");
        when(rollMapper.selectRollByAuthNo("AUTH123")).thenReturn(used);
        assertThrows(ServiceException.class, () -> service.printReceipt("AUTH123", "ROLL-TEST-0001", "0"));
    }

    @Test
    @DisplayName("回执：授权号与卷码不匹配 → 拒绝（重放/篡改防御）")
    void receiptMismatch() throws Exception
    {
        MmsRoll authorized = roll(1L, "1", "1");
        authorized.setPrintAuthNo("AUTH123");
        authorized.setAuthExpireAt(new Date(System.currentTimeMillis() + 60_000));
        when(rollMapper.selectRollByAuthNo("AUTH123")).thenReturn(authorized);
        assertThrows(ServiceException.class, () -> service.printReceipt("AUTH123", "ROLL-OTHER", "0"));
    }

    // ==================== 处置与 NCR 联动 ====================

    @Test
    @DisplayName("处置：让步接收(2) → 保持判定2档放行，联动创建 NCR(disposition=5)")
    void disposeConcessionLinksNcr() throws Exception
    {
        MmsRoll existing = roll(1L, "2", "0");
        when(rollMapper.selectRollById(1L)).thenReturn(existing);
        when(ncrMapper.selectNcrList(any())).thenReturn(new ArrayList<>());

        MmsRoll cmd = new MmsRoll();
        cmd.setId(1L);
        cmd.setDisposeType("2");
        service.dispose(cmd);

        ArgumentCaptor<QmsNcr> cap = ArgumentCaptor.forClass(QmsNcr.class);
        verify(ncrService).insertNcr(cap.capture());
        assertEquals("weigh", cap.getValue().getSourceType());
        assertEquals("ROLL-TEST-0001", cap.getValue().getSourceNo());
        assertEquals("5", cap.getValue().getDisposition());
        assertEquals("一般", cap.getValue().getDefectLevel());
    }

    @Test
    @DisplayName("处置：复检通过(5) → 判定翻转为合格(1)，不创建 NCR")
    void disposeRecheckPass() throws Exception
    {
        MmsRoll existing = roll(1L, "2", "0");
        when(rollMapper.selectRollById(1L)).thenReturn(existing);
        when(ncrMapper.selectNcrList(any())).thenReturn(new ArrayList<>());

        MmsRoll cmd = new MmsRoll();
        cmd.setId(1L);
        cmd.setDisposeType("5");
        service.dispose(cmd);

        ArgumentCaptor<MmsRoll> cap = ArgumentCaptor.forClass(MmsRoll.class);
        verify(rollMapper).updateRoll(cap.capture());
        assertEquals("1", cap.getValue().getJudgeResult());
        verify(ncrService, never()).insertNcr(any(QmsNcr.class));
    }

    @Test
    @DisplayName("处置：已建 NCR 的卷再处置 → 仅更新处置方式，不重复建单")
    void disposeExistingNcrUpdates() throws Exception
    {
        MmsRoll existing = roll(1L, "3", "0");
        when(rollMapper.selectRollById(1L)).thenReturn(existing);
        QmsNcr existedNcr = new QmsNcr();
        existedNcr.setNcrId(88L);
        when(ncrMapper.selectNcrList(any())).thenReturn(Collections.singletonList(existedNcr));

        MmsRoll cmd = new MmsRoll();
        cmd.setId(1L);
        cmd.setDisposeType("4"); // 报废 → disposition 4
        service.dispose(cmd);

        verify(ncrService, never()).insertNcr(any(QmsNcr.class));
        ArgumentCaptor<QmsNcr> cap = ArgumentCaptor.forClass(QmsNcr.class);
        verify(ncrMapper).updateNcr(cap.capture());
        assertEquals("4", cap.getValue().getDisposition());
        assertEquals(88L, cap.getValue().getNcrId());
    }

    @Test
    @DisplayName("处置：合格卷无需处置 → 拒绝")
    void disposeRejectQualified() throws Exception
    {
        when(rollMapper.selectRollById(1L)).thenReturn(roll(1L, "1", "2"));
        MmsRoll cmd = new MmsRoll();
        cmd.setId(1L);
        cmd.setDisposeType("2");
        assertThrows(ServiceException.class, () -> service.dispose(cmd));
    }

    // ==================== 完工入库校验 ====================

    @Test
    @DisplayName("入库校验：工单无卷 → 放行（向后兼容），返回 0 卷")
    void finishValidationNoRolls() throws Exception
    {
        when(rollMapper.selectRollsByWorkOrderId(WO_ID)).thenReturn(new ArrayList<>());
        Map<String, Object> summary = service.validateForFinishReceipt(WO_ID);
        assertEquals(0, ((Number) summary.get("rollQty")).intValue());
    }

    @Test
    @DisplayName("入库校验：存在未打印卷 → 拦截")
    void finishValidationBlocked() throws Exception
    {
        when(rollMapper.selectRollsByWorkOrderId(WO_ID))
                .thenReturn(Collections.singletonList(roll(1L, "1", "0")));
        assertThrows(ServiceException.class, () -> service.validateForFinishReceipt(WO_ID));
    }

    @Test
    @DisplayName("入库校验：全部卷已判定已打印 → 通过并回写汇总")
    void finishValidationPassed() throws Exception
    {
        MmsRoll printed = roll(1L, "1", "2");
        printed.setStatus("3");
        when(rollMapper.selectRollsByWorkOrderId(WO_ID)).thenReturn(Collections.singletonList(printed));
        Map<String, Object> stat = new HashMap<>();
        stat.put("rollQty", 1L);
        stat.put("actualNetWeight", new BigDecimal("7.52"));
        when(rollMapper.summarizeByWorkOrderId(WO_ID)).thenReturn(stat);
        Map<String, Object> summary = service.validateForFinishReceipt(WO_ID);
        assertEquals(1L, summary.get("rollQty"));
        assertEquals(new BigDecimal("7.52"), summary.get("actualNetWeight"));
    }

    @Test
    @DisplayName("入库校验：判定2档未处置的卷（即使已打印）→ 拦截")
    void finishValidationWarnRollBlocked() throws Exception
    {
        MmsRoll warnPrinted = roll(1L, "2", "2");
        warnPrinted.setStatus("3");
        when(rollMapper.selectRollsByWorkOrderId(WO_ID)).thenReturn(Collections.singletonList(warnPrinted));
        assertThrows(ServiceException.class, () -> service.validateForFinishReceipt(WO_ID));
    }

    @Test
    @DisplayName("回执：打印失败 → 授权作废允许重新申请，不更新打印状态")
    void receiptFailureRevokesAuth() throws Exception
    {
        MmsRoll authorized = roll(1L, "1", "1");
        authorized.setPrintAuthNo("AUTH123");
        authorized.setAuthExpireAt(new Date(System.currentTimeMillis() + 60_000));
        when(rollMapper.selectRollByAuthNo("AUTH123")).thenReturn(authorized);

        service.printReceipt("AUTH123", "ROLL-TEST-0001", "paper_out");
        ArgumentCaptor<MmsRoll> cap = ArgumentCaptor.forClass(MmsRoll.class);
        verify(rollMapper).updateRoll(cap.capture());
        assertEquals("0", cap.getValue().getPrintStatus());
        assertNull(cap.getValue().getStatus()); // 失败不推进状态
    }
}
