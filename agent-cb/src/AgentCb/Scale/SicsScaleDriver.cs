using System.Collections.Concurrent;
using System.Diagnostics;
using System.Globalization;
using System.IO.Ports;
using System.Text;
using AgentCb.Util;

namespace AgentCb.Scale;

/// <summary>
/// 梅特勒-托利多 IND231/236 驱动（方案 §3.1 设备接口规范、§9 设备驱动抽象）。
/// <para><b>主路径 SICS level0/1</b>：S（稳态取重，仪表最多等 3s）、SI/SIR、Z（清零）、
/// T/TA（去皮/预置皮重）、DAT/TIM（对时）。响应形如 "S S     12.34 kg"（S=稳态/D=动态/I=不可执行）。</para>
/// <para><b>兜底连续输出</b>：17/18 字节帧 <c>STX + 状态A + 状态B + 6位重量 + 6位皮重 + CR(+校验和)</c>
/// —— 帧同步只认 STX；重量/皮重字段无小数点无符号，小数位由状态 A 低 3 位还原；
/// 状态 B bit3=0 为稳态（持续 ≥500ms 才判稳）、bit0=0 毛/1 净；
/// 18 字节帧末尾为 1 字节校验和（状态A 起至 CR 各字节异或 XOR），校验失败整帧丢弃计数告警（方案 §10 风险 2）。
/// 校验和覆盖范围等细节以手册 30095474 第 6 章为准，PoC 必测。</para>
/// <para><b>线程安全</b>：SerialPort 读取用专用线程 + ConcurrentQueue；命令发送加锁串行；
/// 读数经 <see cref="ReadingUpdated"/> 事件抛出，订阅方须自行 Invoke 到 UI 主线程。</para>
/// <para><b>红线</b>：动态重量一律不返回——<see cref="GetStableWeightAsync"/> 只在稳态返回（方案 §3.1）。</para>
/// </summary>
public sealed class SicsScaleDriver : IScaleDriver
{
    private const byte Stx = 0x02;
    private const byte Etx = 0x03;
    private const byte Cr = 0x0D;
    private const byte Lf = 0x0A;

    private readonly string _portName;
    private readonly int _baud;
    private readonly bool _sicsMode;             // sics_mt=true 主路径走 SICS 命令
    private readonly object _sendLock = new();   // 命令发送串行化（S/Z/TA 不可并发）
    private readonly ConcurrentQueue<string> _sicsResponses = new(); // SICS 行响应队列（读取线程入队）
    private readonly CancellationTokenSource _cts = new();

    private SerialPort? _port;
    private Thread? _readerThread;
    private volatile bool _connected;
    private long _frameErrorCount;

    // ---- 连续输出帧解析状态（仅读取线程访问，无需加锁） ----
    private readonly List<byte> _frameBuf = new();
    private readonly List<byte> _lineBuf = new();
    private bool _inFrame;
    private bool _awaitChecksum;
    private DateTime? _stableSince;             // 稳态起始时刻（判稳 500ms 用）
    private long _latestFrameTick;              // 最近一帧到达的 Environment.TickCount64（新鲜度判断）
    private volatile ScaleReading? _latest;

    public bool IsConnected => _connected;
    public bool IsStable => _latest?.IsStable == true;
    public ScaleReading? LatestReading => _latest;
    public event Action<ScaleReading>? ReadingUpdated;
    public event Action<string>? ErrorOccurred;

    public SicsScaleDriver(string portName, int baud, string protocol)
    {
        _portName = portName;
        _baud = baud;
        _sicsMode = string.Equals(protocol, "sics_mt", StringComparison.OrdinalIgnoreCase);
    }

    public void Connect()
    {
        if (_connected) return;
        var port = new SerialPort(_portName, _baud, Parity.None, 8, StopBits.One)
        {
            ReadTimeout = 200,
            WriteTimeout = 1000,
            Handshake = Handshake.None,
            NewLine = "\n"
        };
        port.Open();
        port.DiscardInBuffer();
        port.DiscardOutBuffer();
        _port = port;
        _connected = true;
        _readerThread = new Thread(ReaderLoop) { IsBackground = true, Name = "ScaleReaderThread" };
        _readerThread.Start();
        Log.Info($"秤已连接 {_portName}@{_baud} 8N1，模式={(_sicsMode ? "SICS(主)+连续输出(兜底)" : "连续输出")}");
    }

    public void Disconnect()
    {
        _cts.Cancel();
        _connected = false;
        try { _port?.Close(); } catch { /* 已关闭 */ }
        try { _port?.Dispose(); } catch { }
        _port = null;
    }

    // ------------------------------------------------------------------
    // 取稳态重量
    // ------------------------------------------------------------------

    /// <inheritdoc />
    public Task<ScaleReading?> GetStableWeightAsync(int timeoutMs = 5000, CancellationToken ct = default)
    {
        return Task.Run(() =>
        {
            var sw = Stopwatch.StartNew();
            if (_sicsMode)
            {
                // 主路径：SICS 'S'。仪表稳态时立即回 "S S ..."；动态时最多等 3s 后回 "S D ..."（§3.1）
                string? resp = null;
                try { resp = SendCommand("S", Math.Min(timeoutMs, 3000)); }
                catch (Exception ex) { ErrorOccurred?.Invoke("S 命令发送失败: " + ex.Message); }

                var r = ParseSicsResponse(resp);
                if (r != null && r.IsStable) return r; // 稳态才返回
                // "S D"（动态）/"S I"（不可执行）/超时：转兜底连续输出判稳，动态重量一律不上传
            }

            // 兜底/continuous 模式：等待已确认稳态（bit3=0 持续≥500ms）且 1s 内有新帧的读数
            while (sw.ElapsedMilliseconds < timeoutMs)
            {
                ct.ThrowIfCancellationRequested();
                var latest = _latest;
                if (latest != null && latest.IsStable &&
                    Environment.TickCount64 - Volatile.Read(ref _latestFrameTick) < 1000)
                {
                    return latest;
                }
                Thread.Sleep(50);
            }
            return null; // 超时未取得稳态：调用方提示人工放稳后重试
        }, ct);
    }

    /// <summary>解析 SICS 响应行："S S w u"=稳态返回；"S D"=动态不返回；"S I"=不可执行。</summary>
    private static ScaleReading? ParseSicsResponse(string? line)
    {
        if (string.IsNullOrWhiteSpace(line)) return null;
        var parts = line.Split(' ', StringSplitOptions.RemoveEmptyEntries);
        if (parts.Length < 2 || parts[0] != "S") return null;
        if (parts[1] == "I") return null;                    // 不可执行（如称量进行中）
        if (parts.Length < 4) return null;
        if (!decimal.TryParse(parts[2], NumberStyles.Float, CultureInfo.InvariantCulture, out var w))
            return null;
        if (parts[1] != "S") return null;                    // "S D" 动态：不返回（§3.1 红线）
        // SICS 'S' 返回显示重量（有皮重时为净重）；皮重以连续帧/工单为准
        return new ScaleReading(w, 0, w, parts[3], true, DateTime.Now);
    }

    // ------------------------------------------------------------------
    // 去皮 / 清零 / 对时
    // ------------------------------------------------------------------

    public Task TareAsync(decimal? presetTare, CancellationToken ct = default) => Task.Run(() =>
    {
        // T=按当前重量去皮；TA=预置皮重（皮重由后端工单下发，方案 §10 对策 1）
        var cmd = presetTare.HasValue
            ? "TA " + presetTare.Value.ToString("0.###", CultureInfo.InvariantCulture)
            : "T";
        var resp = SendCommand(cmd, 2000);
        if (resp == null) throw new TimeoutException("去皮命令无响应");
        if (resp.StartsWith('E')) throw new InvalidOperationException("仪表拒绝去皮: " + resp.Trim()); // ES/EL
        Log.Info($"去皮完成({cmd}): {resp.Trim()}");
    }, ct);

    public Task ZeroAsync(CancellationToken ct = default) => Task.Run(() =>
    {
        var resp = SendCommand("Z", 2000);
        if (resp == null) throw new TimeoutException("清零命令无响应");
        if (resp.StartsWith('E')) throw new InvalidOperationException("仪表拒绝清零: " + resp.Trim());
        Log.Info("清零完成: " + resp.Trim());
    }, ct);

    public Task SyncDateTimeAsync(DateTime serverTimeUtc, CancellationToken ct = default) => Task.Run(() =>
    {
        // 时间以服务器时间为准（方案 §6.1）；仪表日期格式 dd-MM-yy、时间 HH:mm:ss
        var local = serverTimeUtc.ToLocalTime();
        SendCommand("DAT " + local.ToString("dd-MM-yy", CultureInfo.InvariantCulture), 1000);
        SendCommand("TIM " + local.ToString("HH:mm:ss", CultureInfo.InvariantCulture), 1000);
        Log.Info($"仪表对时完成(DAT/TIM): {local:yyyy-MM-dd HH:mm:ss}");
    }, ct);

    // ------------------------------------------------------------------
    // 串口读取线程
    // ------------------------------------------------------------------

    private void ReaderLoop()
    {
        var buf = new byte[256];
        while (!_cts.IsCancellationRequested)
        {
            try
            {
                var port = _port;
                if (port == null || !port.IsOpen) { Thread.Sleep(500); continue; }
                int n = port.BytesToRead;
                if (n <= 0) { Thread.Sleep(10); continue; }
                if (n > buf.Length) n = buf.Length;
                int read = port.Read(buf, 0, n);
                for (int i = 0; i < read; i++) FeedByte(buf[i]);
            }
            catch (Exception ex)
            {
                // 串口异常（拔线/驱动错误）不崩溃主程序：置断线、留痕、尝试重连
                _connected = false;
                ErrorOccurred?.Invoke("秤串口异常: " + ex.Message);
                Log.Error("秤串口读取异常: " + ex.Message);
                Thread.Sleep(1000);
                TryReopen();
            }
        }
    }

    private void TryReopen()
    {
        try
        {
            if (_port != null && !_port.IsOpen)
            {
                _port.Open();
                _port.DiscardInBuffer();
                _connected = true;
                Log.Info("秤串口重连成功");
            }
        }
        catch { /* 下轮循环再试 */ }
    }

    /// <summary>
    /// 单字节状态机：STX 起 <c>_inFrame</c> 帧收集，CR 后 <c>_awaitChecksum</c> 等待可选校验和字节；
    /// 其余字节走行模式（SICS 文本响应以 LF 结尾）。实现 17 字节帧（无校验）与 18 字节帧（有校验）兼容。
    /// </summary>
    private void FeedByte(byte b)
    {
        if (_awaitChecksum)
        {
            _awaitChecksum = false;
            if (b == Stx) { CompleteFrame(_frameBuf, null); BeginFrame(); }
            else if (b is Etx or Lf) { CompleteFrame(_frameBuf, null); _lineBuf.Clear(); }
            else if (b == Cr) { CompleteFrame(_frameBuf, null); }
            else { CompleteFrame(_frameBuf, b); } // 18 字节帧的校验和字节
            return;
        }
        if (_inFrame)
        {
            _frameBuf.Add(b);
            if (b == Cr) { _inFrame = false; _awaitChecksum = true; } // CR 后等 1 个可选校验字节
            return;
        }
        if (b == Stx) { BeginFrame(); return; }
        if (b == Lf)
        {
            if (_lineBuf.Count > 0)
            {
                OnSicsLine(Encoding.ASCII.GetString(_lineBuf.ToArray()));
                _lineBuf.Clear();
            }
            return;
        }
        if (b is Cr or Etx) return; // 行结束符/帧尾冗余字节
        _lineBuf.Add(b);
    }

    private void BeginFrame()
    {
        _inFrame = true;
        _frameBuf.Clear();
        _frameBuf.Add(Stx);
    }

    /// <summary>解析并发布一帧。帧结构：STX(0) A(1) B(2) 重量(3..8) 皮重(9..14) CR(15)。</summary>
    private void CompleteFrame(List<byte> frame, byte? checksum)
    {
        try
        {
            if (frame.Count < 16 || frame[0] != Stx || frame[15] != Cr)
            {
                CountFrameError("帧长度/结构异常");
                return;
            }
            if (checksum.HasValue)
            {
                // 校验和 = 状态A 起至 CR 各字节异或(XOR)，与帧尾校验字节比对；不匹配整帧丢弃（§10 风险 2）
                byte x = 0;
                for (int i = 1; i <= 15; i++) x ^= frame[i];
                if (x != checksum.Value)
                {
                    CountFrameError("校验和不匹配");
                    return;
                }
            }

            int statusA = frame[1];
            int statusB = frame[2];
            int decimals = statusA & 0x07; // 状态A 低 3 位 = 小数位数

            var weightStr = Encoding.ASCII.GetString(frame.ToArray(), 3, 6);
            var tareStr = Encoding.ASCII.GetString(frame.ToArray(), 9, 6);
            decimal? weight = ParseDigits(weightStr, decimals);
            decimal? tare = ParseDigits(tareStr, decimals);
            if (weight == null)
            {
                CountFrameError($"重量字段非法 '{weightStr}'");
                return;
            }

            bool netFlag = (statusB & 0x01) != 0;    // bit0: 0=毛重 1=净重
            bool stableFlag = (statusB & 0x08) == 0; // bit3: 0=稳态 1=动态
            decimal tareVal = tare ?? 0;
            decimal gross = netFlag ? weight.Value + tareVal : weight.Value;
            decimal net = netFlag ? weight.Value : gross - tareVal;

            // 判稳：稳态标志持续 ≥500ms 才认定稳态（方案 §3.1 兜底判稳）
            var ts = DateTime.UtcNow;
            bool confirmed;
            if (stableFlag)
            {
                _stableSince ??= ts;
                confirmed = (ts - _stableSince.Value).TotalMilliseconds >= 500;
            }
            else
            {
                _stableSince = null;
                confirmed = false;
            }

            Volatile.Write(ref _latestFrameTick, Environment.TickCount64);
            var reading = new ScaleReading(gross, tareVal, net, "kg", confirmed, DateTime.Now);
            _latest = reading;
            ReadingUpdated?.Invoke(reading);
        }
        finally
        {
            frame.Clear(); // 复用缓冲（仅读取线程访问）
        }
    }

    /// <summary>重量/皮重字段：6 位数字、无小数点无符号，小数位由状态A还原（§3.1）。非法返回 null。</summary>
    private static decimal? ParseDigits(string s, int decimals)
    {
        var t = s.Trim();
        if (t.Length == 0 || t.Any(c => c < '0' || c > '9')) return null;
        return decimal.Parse(t, NumberStyles.None, CultureInfo.InvariantCulture)
               / (decimal)Math.Pow(10, decimals);
    }

    private void CountFrameError(string reason)
    {
        // 异常帧丢弃并计数告警（§10 风险 2）；限流日志防刷屏
        Interlocked.Increment(ref _frameErrorCount);
        if (Volatile.Read(ref _frameErrorCount) == 1 || Volatile.Read(ref _frameErrorCount) % 50 == 0)
        {
            Log.Error($"秤帧解析错误(累计{Volatile.Read(ref _frameErrorCount)}): {reason}");
            ErrorOccurred?.Invoke($"秤帧解析错误: {reason}");
        }
    }

    private void OnSicsLine(string line)
    {
        // SICS 响应行入队，由 SendCommand 消费；无等待者时由队列自然丢弃
        _sicsResponses.Enqueue(line);
    }

    /// <summary>发送 SICS 命令并等待一行响应；加锁串行、先清残留、超时返回 null。</summary>
    private string? SendCommand(string cmd, int timeoutMs)
    {
        var port = _port;
        if (port == null || !_connected) throw new InvalidOperationException("秤未连接");
        lock (_sendLock)
        {
            while (_sicsResponses.TryDequeue(out _)) { } // 丢弃上一条命令的残留响应
            port.Write(cmd + "\r\n");
            var deadline = Environment.TickCount64 + timeoutMs;
            while (Environment.TickCount64 < deadline)
            {
                if (_sicsResponses.TryDequeue(out var line)) return line;
                Thread.Sleep(20);
            }
            return null; // 超时（S 命令仪表最多等 3s，§3.1）
        }
    }

    public void Dispose()
    {
        Disconnect();
        _cts.Dispose();
    }
}
