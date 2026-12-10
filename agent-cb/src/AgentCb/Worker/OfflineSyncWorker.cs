using AgentCb.Api;
using AgentCb.Offline;
using AgentCb.Util;

namespace AgentCb.Worker;

/// <summary>
/// 离线补传 Worker（任务模块要求 6）：网络恢复后逐条调 /agent/sync/offline 补传断网期称重记录。
/// <para>逐条发送以便精确删除成功条目；后端按幂等键 workOrderId+deviceCode+agentSeq 去重，
/// Agent 侧按 agentSeq 删除本地队列 → 不重不漏（方案 §6.1 / §11 验收项 5）。</para>
/// </summary>
public sealed class OfflineSyncWorker : IDisposable
{
    private static readonly TimeSpan Interval = TimeSpan.FromSeconds(30);

    private readonly OpenApiClient _api;
    private readonly OfflineStore _store;
    private readonly CancellationTokenSource _cts = new();
    private readonly SemaphoreSlim _flushGate = new(1, 1);
    private Task? _loop;
    private volatile bool _triggered;

    /// <summary>队列剩余条数变化（UI 展示"离线队列 N 卷"）；订阅方须自行 Invoke 到 UI 线程。</summary>
    public event Action<int>? QueueCountChanged;

    public OfflineSyncWorker(OpenApiClient api, OfflineStore store)
    {
        _api = api;
        _store = store;
    }

    public void Start()
    {
        _loop = Task.Run(() => LoopAsync(_cts.Token));
    }

    /// <summary>心跳恢复在线时立即触发一轮补传。</summary>
    public void TriggerNow() => _triggered = true;

    private async Task LoopAsync(CancellationToken ct)
    {
        while (!ct.IsCancellationRequested)
        {
            try
            {
                await Task.Delay(Interval, ct);
            }
            catch (OperationCanceledException) { return; }
            try { await FlushAsync(ct); }
            catch (OperationCanceledException) { return; }
            catch (Exception ex) { Log.Error("离线补传异常: " + ex.Message); } // 不崩溃主程序
        }
    }

    /// <summary>执行一轮补传；可被 TriggerNow 的外部调用与定时循环并发，用信号量串行。</summary>
    public async Task FlushAsync(CancellationToken ct)
    {
        await _flushGate.WaitAsync(ct);
        try
        {
            var records = _store.ReadAll();
            if (records.Count == 0) return;
            Log.Info($"开始离线补传，共 {records.Count} 条");
            foreach (var rec in records) // 逐条补传：成功一条删一条，失败即停等下轮
            {
                ct.ThrowIfCancellationRequested();
                try
                {
                    await _api.SyncOfflineAsync(new List<WeighRecord> { rec }, ct);
                    _store.RemoveFinished(new[] { rec.AgentSeq }); // 按 agentSeq 幂等删除
                    QueueCountChanged?.Invoke(_store.Count);
                }
                catch (Exception ex)
                {
                    Log.Error($"补传失败(seq={rec.AgentSeq})，下轮再试: {ex.Message}");
                    return; // 网络仍不可用，停止本轮
                }
            }
            Log.Info($"离线补传完成，剩余 {_store.Count} 条");
        }
        finally
        {
            _flushGate.Release();
        }
    }

    public void Dispose()
    {
        _cts.Cancel();
        _cts.Dispose();
        _flushGate.Dispose();
    }
}
