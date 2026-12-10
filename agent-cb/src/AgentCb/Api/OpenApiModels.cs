using System.Text.Json.Serialization;

namespace AgentCb.Api;

/// <summary>称重提交记录（方案 §6.1 POST /agent/weigh 请求体）。</summary>
public sealed class WeighRecord
{
    public string DeviceCode { get; set; } = "";

    /// <summary>工单 id（称重发生时完工单可能尚未创建，卷先挂工单，方案 §7 改造点 3）。</summary>
    public long WorkOrderId { get; set; }

    public decimal GrossWeight { get; set; }

    /// <summary>皮重（由工单下发口径，后端校验 净重=毛−皮，方案 §10 对策 1）。</summary>
    public decimal TareWeight { get; set; }

    /// <summary>秤编号（设备登记 qms_gauge，调试期用 DeviceCode）。</summary>
    public string ScaleNo { get; set; } = "";

    /// <summary>称重时刻 = 服务器时间（硬边界：时间以服务器时间为准）。</summary>
    public DateTime WeighedTime { get; set; }

    /// <summary>Agent 侧幂等序号（持久化自增，断电重启不重置；幂等键 workOrderId+deviceCode+agentSeq）。</summary>
    public long AgentSeq { get; set; }
}

/// <summary>称重判定响应（方案 §6.1：weigh 返回判定结果与卷码；不合格返回判定详情，Agent 只展示）。</summary>
public sealed class WeighResponse
{
    public string RollCode { get; set; } = "";

    /// <summary>1=合格(内控) 2=待复检/让步(国标内超内控) 3=不合格(禁打)，判定口径见方案 §7。</summary>
    public int JudgeResult { get; set; }

    public string JudgeMsg { get; set; } = "";
    public decimal NetWeight { get; set; }
    public decimal Deviation { get; set; }
    public decimal ValMin { get; set; }
    public decimal ValMax { get; set; }
}

/// <summary>打印授权响应（方案 §6.1：authNo 有效期 5 分钟、一次性核销）。</summary>
public sealed class AuthorizeResponse
{
    public string AuthNo { get; set; } = "";

    /// <summary>授权过期时刻（服务器时间）。</summary>
    /// <summary>后端返回 yyyy-MM-dd HH:mm:ss 字符串（联调契约对齐）。</summary>
    public string ExpireAt { get; set; } = "";

    /// <summary>后端渲染好的最终标签文本（tspl/zpl），Agent 原样发送，不二次渲染（任务模块要求 4）。</summary>
    public string Tspl { get; set; } = "";
}

/// <summary>打印回执（方案 §6.1：result=0 成功，其他为失败原因；authNo 一次性核销）。</summary>
public sealed class PrintReceiptRequest
{
    public string AuthNo { get; set; } = "";
    public string RollCode { get; set; } = "";
    public string Result { get; set; } = "0";
}

/// <summary>心跳响应（方案 §6.1：回传待办与配置版本；serverTime 用于 Agent 对时）。</summary>
public sealed class HeartbeatResponse
{
    /// <summary>服务器时间（格式以联调为准，HeartbeatWorker 解析并计算时差）。</summary>
    public string ServerTime { get; set; } = "";

    public int PendingCount { get; set; }
    public string ConfigVersion { get; set; } = "";
    // 工位屏统计（boardStats 随心跳带回）
    public int Weighed { get; set; }
    public int Qualified { get; set; }
    public int Warn { get; set; }
    public int Reject { get; set; }
    public double? QualifiedRate { get; set; }
}

/// <summary>今日看板卷记录（/agent/today）。</summary>
public sealed class TodayRoll
{
    public string RollCode { get; set; } = "";
    public string MachineNo { get; set; } = "";
    public decimal? NetWeight { get; set; }
    public int JudgeResult { get; set; }
    public string PrintStatus { get; set; } = "";
    public string WeighedTime { get; set; } = "";
}

/// <summary>称重任务候选（方案 §6.1 GET /agent/task：单工单返回待确认态，多工单返回候选列表）。</summary>
public sealed class AgentTaskCandidate
{
    public long WorkOrderId { get; set; }
    public string WorkOrderNo { get; set; } = "";
    public long ProductId { get; set; }
    public string ProductName { get; set; } = "";
    public string SpecModel { get; set; } = "";
    public string MachineNo { get; set; } = "";
    public decimal? TargetVal { get; set; }
    public decimal? GbValMin { get; set; }
    public decimal? GbValMax { get; set; }
    public string Unit { get; set; } = "";
    public long? StandardId { get; set; }
    public int RolledQty { get; set; }
    public decimal? PlanQty { get; set; }
    public string MaterialName { get; set; } = "";
    public string Spec { get; set; } = "";
    public decimal NominalNetWeight { get; set; }
    public decimal ValMin { get; set; }
    public decimal ValMax { get; set; }
    public decimal TareWeight { get; set; }
    public string LabelTemplateVersion { get; set; } = "";
}

/// <summary>任务接口响应（§9 交互：工单+规格+标称净重+公差，工人零选择只确认）。</summary>
public sealed class AgentTaskResponse
{
    /// <summary>单工单时的工单（多工单时为空，取 Candidates）。</summary>
    public AgentTaskCandidate? Current { get; set; }

    /// <summary>后端返回字段名（tasks）；联调契约对齐 2026-12-09。</summary>
    public List<AgentTaskCandidate> Tasks { get; set; } = new();

    /// <summary>候选列表：只含本机台已派工工单（已完成/取消派工禁止带出，方案 §9）。</summary>
    public List<AgentTaskCandidate> Candidates { get; set; } = new();
}

/// <summary>后端统一响应包裹（RuoYi AjaxResult 风格 {code, msg, data}；字段名以 OpenMesController 联调为准）。</summary>
public sealed class ApiEnvelope<T>
{
    public int Code { get; set; }
    public string Msg { get; set; } = "";
    public T? Data { get; set; }
}

/// <summary>后端返回业务失败（envelope code != 200）或 HTTP 非 2xx 时抛出。</summary>
public sealed class ApiException : Exception
{
    public ApiException(string message) : base(message) { }
}
