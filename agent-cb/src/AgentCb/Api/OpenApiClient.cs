using System.Net;
using System.Text;
using System.Text.Json;
using AgentCb.Config;
using AgentCb.Util;

namespace AgentCb.Api;

/// <summary>
/// 后端 OpenAPI 客户端（方案 §6.1 Agent ↔ 后端 6 类请求；X-API-Key 统一鉴权，一工位一 Key）。
/// <para>硬边界：Agent 只做设备 I/O 与缓存——判定/授权全部来自后端；本类不做任何本地判定。</para>
/// <para>所有方法可能抛 <see cref="ApiException"/> 或网络异常，调用方必须 try-catch（异常不崩溃主程序）。</para>
/// </summary>
public sealed class OpenApiClient
{
    /// <summary>与后端 OpenMesController 的 6 条路径（方案 §6.1）。</summary>
    public const string PathTask = "/openapi/v1/mes/agent/task";
    public const string PathWeigh = "/openapi/v1/mes/agent/weigh";
    public const string PathAuthorize = "/openapi/v1/mes/agent/print/authorize";
    public const string PathReceipt = "/openapi/v1/mes/agent/print/receipt";
    public const string PathSyncOffline = "/openapi/v1/mes/agent/sync/offline";
    public const string PathHeartbeat = "/openapi/v1/mes/agent/heartbeat";
    public const string PathToday = "/openapi/v1/mes/agent/today";

    // JsonSerializerDefaults.Web = camelCase 序列化 + 大小写不敏感反序列化（字段名以联调为准，见 README 契约表）
    private static readonly JsonSerializerOptions JsonOpts = new(JsonSerializerDefaults.Web)
    { NumberHandling = System.Text.Json.Serialization.JsonNumberHandling.AllowReadingFromString };

    private readonly HttpClient _http;
    private readonly string _deviceCode;

    public OpenApiClient(AppConfig cfg)
    {
        _deviceCode = cfg.DeviceCode;
        _http = new HttpClient
        {
            BaseAddress = new Uri(cfg.ServerBaseUrl.TrimEnd('/') + "/"),
            Timeout = TimeSpan.FromSeconds(10) // 短轮询 1s 起步（方案 §2），超时不宜过长
        };
        _http.DefaultRequestHeaders.Add("X-API-Key", cfg.ApiKey);
    }

    public string DeviceCode => _deviceCode;

    /// <summary>取当前工位正在执行的工单（单工单待确认态 / 多工单候选列表，候选只限本机台已派工工单）。</summary>
    public async Task<AgentTaskResponse> GetTaskAsync(string deviceCode, CancellationToken ct = default)
    {
        var env = await GetAsync<AgentTaskResponse>($"{PathTask}?deviceCode={Uri.EscapeDataString(deviceCode)}", ct);
        return env.Data ?? throw new ApiException("task 响应缺少 data");
    }

    /// <summary>提交称重；幂等键 workOrderId+deviceCode+agentSeq（方案 §6.1）。</summary>
    public async Task<WeighResponse> SubmitWeighAsync(WeighRecord record, CancellationToken ct = default)
    {
        var env = await PostAsync<WeighResponse>(PathWeigh, record, ct);
        return env.Data ?? throw new ApiException("weigh 响应缺少 data");
    }

    /// <summary>合格卷申请打印授权（rollCode 幂等）；返回的 tspl/zpl 即最终打印内容，Agent 原样发送。</summary>
    public async Task<AuthorizeResponse> AuthorizePrintAsync(string rollCode, CancellationToken ct = default)
    {
        var env = await PostAsync<AuthorizeResponse>(PathAuthorize, new { rollCode }, ct);
        return env.Data ?? throw new ApiException("authorize 响应缺少 data");
    }

    /// <summary>打印回执核销（authNo 一次性；result="0" 成功，其他为失败原因）。</summary>
    public async Task PrintReceiptAsync(string authNo, string rollCode, string result, CancellationToken ct = default)
    {
        await PostAsync<object>(PathReceipt, new { authNo, rollCode, result }, ct);
    }

    /// <summary>断网恢复批量补传称重记录；后端按 weigh 幂等键去重，Agent 再按 agentSeq 逐条删除本地队列。</summary>
    public async Task SyncOfflineAsync(List<WeighRecord> records, CancellationToken ct = default)
    {
        await PostAsync<object>(PathSyncOffline, records, ct);
    }

    /// <summary>心跳；回传待办与配置版本，serverTime 用于开机对时（硬边界：时间以服务器时间为准）。</summary>
    /// <summary>工位屏今日看板（统计+今日卷列表），随心跳/定时刷新；返回 data 节点原始 JSON。</summary>
    public async Task<System.Text.Json.JsonElement> GetTodayAsync(string deviceCode, CancellationToken ct = default)
    {
        var env = await GetAsync<System.Text.Json.JsonElement>(PathToday + "?deviceCode=" + Uri.EscapeDataString(deviceCode), ct);
        return env.Data.ValueKind == System.Text.Json.JsonValueKind.Undefined
            ? throw new ApiException("today 响应缺少 data")
            : env.Data;
    }

    public async Task<HeartbeatResponse> HeartbeatAsync(string deviceCode, CancellationToken ct = default)
    {
        var env = await GetAsync<HeartbeatResponse>($"{PathHeartbeat}?deviceCode={Uri.EscapeDataString(deviceCode)}", ct);
        return env.Data ?? throw new ApiException("heartbeat 响应缺少 data");
    }

    // ------------------------------------------------------------------

    private async Task<ApiEnvelope<T>> GetAsync<T>(string path, CancellationToken ct)
    {
        try
        {
            using var resp = await _http.GetAsync(path, ct);
            var body = await resp.Content.ReadAsStringAsync(ct);
            return ParseEnvelope<T>(resp.StatusCode, body);
        }
        catch (ApiException) { throw; }
        catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException or InvalidOperationException)
        {
            throw new ApiException($"请求 {path} 失败: {ex.Message}"); // 统一转 ApiException 便于上层区分
        }
    }

    private async Task<ApiEnvelope<T>> PostAsync<T>(string path, object body, CancellationToken ct)
    {
        try
        {
            var json = JsonSerializer.Serialize(body, JsonOpts);
            using var content = new StringContent(json, Encoding.UTF8, "application/json");
            using var resp = await _http.PostAsync(path, content, ct);
            var respBody = await resp.Content.ReadAsStringAsync(ct);
            return ParseEnvelope<T>(resp.StatusCode, respBody);
        }
        catch (ApiException) { throw; }
        catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException or InvalidOperationException)
        {
            throw new ApiException($"请求 {path} 失败: {ex.Message}");
        }
    }

    /// <summary>解析 {code, msg, data} 包裹：HTTP 非 2xx 或 code!=200 抛 ApiException；code 缺省视为成功。</summary>
    private static ApiEnvelope<T> ParseEnvelope<T>(HttpStatusCode status, string body)
    {
        if (status != HttpStatusCode.OK)
            throw new ApiException($"HTTP {(int)status}: {Truncate(body)}");
        ApiEnvelope<T>? env;
        try { env = JsonSerializer.Deserialize<ApiEnvelope<T>>(body, JsonOpts); }
        catch (JsonException ex)
        {
            throw new ApiException($"响应 JSON 解析失败({Truncate(body)}): {ex.Message}");
        }
        if (env == null)
            throw new ApiException("响应为空");
        // code==0 视为响应未带包裹（直接返回 data 的兼容情形）；非 200 为业务失败
        if (env.Code != 0 && env.Code != 200)
            throw new ApiException($"后端业务失败(code={env.Code}): {env.Msg}");
        return env;
    }

    private static string Truncate(string s) => s.Length <= 200 ? s : s[..200] + "…";
}
