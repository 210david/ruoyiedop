using AgentCb.Util;

namespace AgentCb.Scale;

/// <summary>
/// 一次秤读数（方案 §9 设备驱动抽象：换设备不改业务）。
/// Gross/Tare/Net 单位 kg；IsStable=true 表示已确认稳态（动态重量一律不上传、不判定，方案 §3.1）。
/// </summary>
public sealed record ScaleReading(
    decimal GrossWeight,
    decimal TareWeight,
    decimal NetWeight,
    string Unit,
    bool IsStable,
    DateTime Timestamp);

/// <summary>
/// 秤驱动接口（方案 §9：IScaleDriver——connect/取稳态/去皮/清零/读连续帧）。
/// 换秤品牌只需新增实现类，配置 ScaleProtocol 选驱动；后端 OpenAPI、判定逻辑、模板不动。
/// </summary>
public interface IScaleDriver : IDisposable
{
    /// <summary>串口是否已连接。</summary>
    bool IsConnected { get; }

    /// <summary>最近一次读数是否已确认稳态（连续帧 bit3=0 持续 ≥500ms，方案 §3.1）。</summary>
    bool IsStable { get; }

    /// <summary>最近一次解析成功的读数（含动态帧，供 UI 实时大字显示）。</summary>
    ScaleReading? LatestReading { get; }

    /// <summary>每帧/每次解析成功回调（串口读取线程触发，订阅方须自行切回 UI 线程）。</summary>
    event Action<ScaleReading>? ReadingUpdated;

    /// <summary>串口/解析异常回调（订阅方须自行切回 UI 线程）。</summary>
    event Action<string>? ErrorOccurred;

    void Connect();
    void Disconnect();

    /// <summary>
    /// 取稳态重量：SICS 'S' 主路径（最多等 3s），失败兜底连续输出判稳（bit3=0 持续 ≥500ms）。
    /// 超时/动态返回 null——动态重量一律不返回（方案 §3.1 红线）。
    /// </summary>
    Task<ScaleReading?> GetStableWeightAsync(int timeoutMs = 5000, CancellationToken ct = default);

    /// <summary>去皮。presetTare=null 发 T（当前去皮），有值发 TA 预置皮重（皮重由工单下发，方案 §10 对策 1）。</summary>
    Task TareAsync(decimal? presetTare, CancellationToken ct = default);

    /// <summary>清零（SICS 'Z'）。</summary>
    Task ZeroAsync(CancellationToken ct = default);

    /// <summary>DAT/TIM 仪表对时：时间以服务器时间为准（方案 §6.1），serverTimeUtc 为服务器 UTC 时间。</summary>
    Task SyncDateTimeAsync(DateTime serverTimeUtc, CancellationToken ct = default);
}
