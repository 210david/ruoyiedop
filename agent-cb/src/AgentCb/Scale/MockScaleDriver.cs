using System.Globalization;
using AgentCb.Util;

namespace AgentCb.Scale;

/// <summary>
/// 模拟秤驱动（PoC 前无真实秤/打印机环境时使用）。
/// <para>· ScaleProtocol = "mock" 时由 MainForm 装配；</para>
/// <para>· MockWeights 配置循环取值作为毛重（默认覆盖三档判定：7.52 合格 / 8.25 不合格 / 7.65 超内控在国标内）；</para>
/// <para>· LatestReading 由内部定时器产生 ±0.005kg 波动，模拟"实时大字"显示；</para>
/// <para>· 恒为稳态——GetStableWeightAsync 立即返回，不模拟动态重量。</para>
/// </summary>
public sealed class MockScaleDriver : IScaleDriver
{
    private readonly string[] _weights;
    private int _idx;
    private decimal _current;
    private readonly System.Threading.Timer _ticker;
    private readonly Random _rand = new();

    public bool IsConnected { get; private set; }

    public bool IsStable { get; private set; }

    public ScaleReading? LatestReading { get; private set; }

    public event Action<ScaleReading>? ReadingUpdated;

    public event Action<string>? ErrorOccurred;

    /// <summary>mockWeights：逗号分隔的毛重序列（kg），循环取值；tare 固定 0.35（真实场景由工单下发）。</summary>
    public MockScaleDriver(string mockWeights)
    {
        _weights = (string.IsNullOrWhiteSpace(mockWeights)
                ? "7.52,8.25,7.65"
                : mockWeights)
            .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        _current = Parse(_weights[0]);
        _ticker = new System.Threading.Timer(_ =>
        {
            // 模拟实时读数小幅波动，IsStable 常为 true（模拟秤恒稳）
            decimal jitter = 0m; // 模拟模式恒定显示（真实秤的实时波动由 SicsScaleDriver 帧数据呈现）
            LatestReading = new ScaleReading(_current + jitter, 0m, _current + jitter, "kg", true, DateTime.Now);
            ReadingUpdated?.Invoke(LatestReading);
        }, null, 300, 300);
    }

    private static decimal Parse(string s)
        => decimal.Parse(s.Trim(), CultureInfo.InvariantCulture);

    public void Connect()
    {
        IsConnected = true;
        IsStable = true;
        Log.Info($"MOCK秤 已连接，毛重序列: {string.Join(',', _weights)}");
    }

    public void Disconnect()
    {
        IsConnected = false;
        _ticker.Dispose();
    }

    /// <summary>取稳态：循环取 MockWeights 序列的下一个值（读数皮重 0；实际提交皮重由工单下发）。</summary>
    public Task<ScaleReading?> GetStableWeightAsync(int timeoutMs = 5000, CancellationToken ct = default)
    {
        var gross = Parse(_weights[_idx % _weights.Length]);
        _idx++;
        _current = gross;
        var reading = new ScaleReading(gross, 0m, gross, "kg", true, DateTime.Now);
        LatestReading = reading;
        ReadingUpdated?.Invoke(reading);
        return Task.FromResult<ScaleReading?>(reading);
    }

    public Task TareAsync(decimal? presetTare, CancellationToken ct = default) => Task.CompletedTask;

    public Task ZeroAsync(CancellationToken ct = default) => Task.CompletedTask;

    public Task SyncDateTimeAsync(DateTime serverTimeUtc, CancellationToken ct = default) => Task.CompletedTask;

    public void Dispose() => Disconnect();
}
