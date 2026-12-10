package com.ruoyi.mms.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.mms.domain.MmsRoll;

/**
 * 称重打标-卷级判定 Service接口
 *
 * 红线：判定与授权只发生在后端事务内；不合格全链路禁打；重量字段禁止 UPDATE（更正走作废重称）。
 *
 * @author ruoyi
 */
public interface IMmsRollService
{
    /**
     * 取当前工位称重任务：按 deviceCode → 绑定机台 → 进行中派工单
     * 单工单返回待确认态，多工单返回候选列表（零选择只确认）
     */
    Map<String, Object> getTask(String deviceCode);

    /**
     * 提交称重并判定（幂等键 workOrderId+deviceId+agentSeq）
     * 事务内：取标准 → 判定 → 写 mms_roll + qms_insp_item（必要时建 FQC 任务）→ 谱系 weigh/judge
     */
    MmsRoll submitWeigh(MmsRoll submit);

    /**
     * 合格卷申请打印授权：签发一次性授权号（5分钟有效），返回渲染后的标签内容
     */
    MmsRoll authorizePrint(String rollCode);

    /**
     * 打印回执核销（一次性）：成功则 print_status=2、status→3；谱系 print
     */
    int printReceipt(String authNo, String rollCode, String result);

    /**
     * 补打：重新签发授权（print_status=3），记录补打人
     */
    MmsRoll reprint(String rollCode, String operName);

    /**
     * 作废（需权限+原因）
     */
    int voidRoll(Long id, String reason, String operName);

    /**
     * 不合格处置：2让步接收 3返工 4报废 5复检通过
     */
    int dispose(MmsRoll roll);

    /**
     * 完工入库确认校验：该工单所有卷已判定通过且已打印，回写卷数/总净重
     * 返回 Map：rollQty / actualNetWeight；不满足抛 ServiceException
     */
    Map<String, Object> validateForFinishReceipt(Long workOrderId);

    /**
     * 工位大屏统计：今日称重/合格/异常
     */
    Map<String, Object> boardStats(String deviceCode);

    /** 工位屏今日看板：统计 + 今日卷列表 */
    Map<String, Object> boardDetail(String deviceCode);

    /**
     * 卷明细查询
     */
    List<MmsRoll> selectRollList(MmsRoll roll);

    MmsRoll selectRollByCode(String rollCode);
}
