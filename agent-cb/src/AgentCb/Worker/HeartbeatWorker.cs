using System.Globalization;
using AgentCb.Api;
using AgentCb.Util;

namespace AgentCb.Worker;

/// <summary>
/// 心跳 Worker（任务模块要求 8 / 方案 §6.1 GET /agent/heartbeat）。
/// <para>· 开机先心跳一次拿 serverTime（硬边界：时间以服务器时间为准，§6.1）；</para>
/// <para>· 定时心跳维持在线状态，断网时通过 ConnectivityChanged 通知 UI 显示离线；</para>
/// <para>· 心跳同时是离线补传的触发信号（恢复在线 → OfflineSyncWorker.TriggerNow）。</para>
/// </summary>
public sealed class HeartbeatWorker : IDisposable
{
    private readonly OpenApiClient _api;
    private readonly TimeSpan _interval;
    private readonly CancellationTokenSource _cts = new();

    private TimeSpan _offset = TimeSpan.Zero; // 服务器UTC时间 − 本地UTC时间，由最近一次成功心跳校准
    private Task? _loop;

    /// <summary>服务端是否可达（UI 依据此显示在线/离线）。</summary>
    public bool IsOnline { get; private set; }

    /// <summary>当前服务器 UTC 时间（本地时钟 + 校准偏移；称重时刻一律用它，§6.1）。</summary>
    public DateTime ServerTimeUtc => DateTime.UtcNow + _offset;

    /// <summary>在线状态变化（true=恢复在线 false=断网）；订阅方须自行 Invoke 到 UI 线程。</summary>
    public event Action<bool>? ConnectivityChanged;

    /// <summary>每次成功心跳（携带服务器时间）；订阅方须自行 Invoke 到 UI 线程。</summary>
    public event Action<DateTime>? ServerTimeSynced;

    public HeartbeatWorker(OpenApiClient api, TimeSpan interval)
    {
        _api = api;
        _interval = interval;
    }

    /// <summary>立即心跳一次（开机先同步服务器时间），随后起定时循环。</summary>
    public async Task StartAsync()
    {
        await BeatOnceAsync();
        _loop = Task.Run(() => LoopAsync(_cts.Token));
    }

    private async Task LoopAsync(CancellationToken ct)
    {
        while (!ct.IsCancellationRequested)
        {
            try
            {
                await Task.Delay(_interval, ct);
                await BeatOnceAsync();
            }
            catch (OperationCanceledException) { return; }
            catch (Exception ex)
            {
                // 心跳异常不崩溃主程序；网络抖动由下一轮恢复
                Log.Error("心跳异常: " + ex.Message);
                SetOnline(false);
            }
        }
    }

    private async Task BeatOnceAsync()
    {
        try
        {
            var hb = await _api.HeartbeatAsync(_api.DeviceCode);
            // serverTime 解析：格式以联调为准；此处按 UTC 解析（ISO8601 'Z' 尾缀），
            // 若后端返回本地时间字符串需在联调时对齐时区口径（见 README 契约表备注）
            // 后端 serverTime 为服务器本地时间字符串（如 "2026-12-09 20:01:01"）：
            // 带 Z/偏移则按 UTC 解析，否则按本地时间解析（联调契约对齐 2026-12-09）
            var style = (hb.ServerTime.EndsWith("Z") || System.Text.RegularExpressions.Regex.IsMatch(hb.ServerTime, @"[+-]\d{2}:?\d{2}$"))
                ? DateTimeStyles.AssumeUniversal | DateTimeStyles.AdjustToUniversal
                : DateTimeStyles.AssumeLocal | DateTimeStyles.AdjustToUniversal;
            if (DateTime.TryParse(hb.ServerTime, CultureInfo.InvariantCulture, style, out var serverUtc))
            {
                _offset = serverUtc - DateTime.UtcNow;
            }
            SetOnline(true);
            ServerTimeSynced?.Invoke(ServerTimeUtc);
        }
        catch (Exception ex)
        {
            Log.Error("心跳失败(服务端不可达): " + ex.Message);
            SetOnline(false);
        }
    }

    private void SetOnline(bool online)
    {
        var changed = IsOnline != online;
        IsOnline = online;
        if (changed) ConnectivityChanged?.Invoke(online);
    }

    public void Dispose()
    {
        _cts.Cancel();
        _cts.Dispose();
    }
}
