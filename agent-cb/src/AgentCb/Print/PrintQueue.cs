using System.Diagnostics;
using System.Net.Sockets;
using System.Text;
using System.Threading.Channels;
using AgentCb.Util;

namespace AgentCb.Print;

/// <summary>
/// 打印队列：TcpClient 连 printerIp:9100 发送标签文本（方案 §9 PrintQueue）。
/// <para>· 失败重试 3 次（间隔 2s/5s/10s）；发送成功回调 result="0"（触发 PrintReceipt 核销），
/// 最终失败回调 result=失败原因。</para>
/// <para>· 打印机离线时任务排队：3 轮快速重试失败后，回调失败原因一次，任务保留在队列、
/// 60s 后循环重试，直到打印机恢复（authNo 5 分钟过期导致核销被拒时走后端补打流程，见 README）。</para>
/// <para>· 发送内容为后端 authorize 返回的最终标签文本，原样字节写出，不二次渲染（§6.1）。</para>
/// </summary>
public sealed class PrintQueue : IDisposable
{
    private sealed record PrintJob(string AuthNo, string RollCode, string Content, bool FailureReported);

    private static readonly int[] RetryDelaysMs = { 2000, 5000, 10000 }; // 失败重试间隔 2s/5s/10s
    private const int OfflineRetryDelayMs = 60_000;                      // 打印机离线后的慢速重试

    private readonly Channel<PrintJob> _channel = Channel.CreateUnbounded<PrintJob>(
        new UnboundedChannelOptions { SingleReader = true });

    private readonly string _ip;
    private readonly int _port;
    private readonly Func<string, string, string, Task> _receiptCallback; // (authNo, rollCode, result)
    private readonly Task _worker;
    private readonly CancellationTokenSource _cts = new();

    private readonly bool _mockPrint;

    public PrintQueue(string ip, int port, Func<string, string, string, Task> receiptCallback, bool mockPrint = false)
    {
        _ip = ip;
        _port = port;
        _receiptCallback = receiptCallback;
        _mockPrint = mockPrint;
        _worker = Task.Run(WorkerLoopAsync);
    }

    /// <summary>入队一个打印任务（authNo/rollCode 用于回执核销；content 为最终标签文本）。</summary>
    public void Enqueue(string authNo, string rollCode, string content)
    {
        _channel.Writer.TryWrite(new PrintJob(authNo, rollCode, content, false));
        Log.Info($"打印任务入队: {rollCode}");
    }

    private async Task WorkerLoopAsync()
    {
        try
        {
            while (await _channel.Reader.WaitToReadAsync(_cts.Token))
            {
                while (_channel.Reader.TryRead(out var job))
                {
                    try { await ProcessJobAsync(job); }
                    catch (OperationCanceledException) { return; }
                    catch (Exception ex) { Log.Error($"打印任务处理异常({job.RollCode}): {ex.Message}"); }
                }
            }
        }
        catch (OperationCanceledException) { /* 停机 */ }
    }

    private async Task ProcessJobAsync(PrintJob job)
    {
        bool sent = false;
        string? lastErr = null;
        for (int i = 0; i < RetryDelaysMs.Length && !sent; i++)
        {
            try
            {
                await SendOnceAsync(job.Content, _cts.Token);
                sent = true;
            }
            catch (Exception ex)
            {
                lastErr = ex.Message;
                Log.Error($"打印发送失败(第{i + 1}/3次, {job.RollCode}): {lastErr}");
                if (i < RetryDelaysMs.Length - 1)
                    await Task.Delay(RetryDelaysMs[i], _cts.Token);
            }
        }

        if (sent)
        {
            Log.Info($"打印发送成功: {job.RollCode}");
            // 发送成功回调 result=0 → 上层调 PrintReceipt 核销授权（方案 §6.1 顺序：判定→授权→打印→回执→入库）
            await SafeCallbackAsync(job.AuthNo, job.RollCode, "0");
        }
        else
        {
            if (!job.FailureReported)
                await SafeCallbackAsync(job.AuthNo, job.RollCode, "打印失败: " + lastErr);
            // 打印机离线：任务留在队列慢速重试（FailureReported=true 避免重复回调失败原因）
            await Task.Delay(OfflineRetryDelayMs, _cts.Token);
            _channel.Writer.TryWrite(job with { FailureReported = true });
        }
    }

    /// <summary>单次发送：mock 模式直接模拟成功；TCP 连接 5s 超时，标签文本原样写出后立即关闭（RAW 9100 无响应语义）。</summary>
    private async Task SendOnceAsync(string content, CancellationToken ct)
    {
        if (_mockPrint)
        {
            // 模拟打印（PoC 前无打印机环境）：内容写入 mock-print.log，供检查变量替换与版式
            var logPath = Path.Combine(AppContext.BaseDirectory, "mock-print.log");
            await File.AppendAllTextAsync(logPath,
                $"==== {DateTime.Now:yyyy-MM-dd HH:mm:ss} ====\n{content}\n\n", ct);
            await Task.Delay(300, ct);
            Log.Info("MOCK 打印成功（内容已写入 mock-print.log）");
            return;
        }
        using var client = new TcpClient();
        var connectTask = client.ConnectAsync(_ip, _port, ct);
        var finished = await Task.WhenAny(connectTask.AsTask(), Task.Delay(5000, ct));
        if (!client.Connected)
            throw new IOException($"连接打印机 {_ip}:{_port} 超时/失败");

        // TSPL 中文需 GB18030 双字节；ZPL 模板中文一般在模板内以 ^CI 编码声明。
        // 无 char>127 的内容按 ASCII；编码策略以 PoC 实测为准（§10 风险 8）。
        var payload = content.Any(c => c > 127)
            ? Encoding.GetEncoding("GB18030").GetBytes(content)
            : Encoding.ASCII.GetBytes(content);

        await using var stream = client.GetStream();
        await stream.WriteAsync(payload, ct);
        await stream.FlushAsync(ct);
    }

    private async Task SafeCallbackAsync(string authNo, string rollCode, string result)
    {
        try { await _receiptCallback(authNo, rollCode, result); }
        catch (Exception ex) { Log.Error($"打印回调异常({rollCode}): {ex.Message}"); }
    }

    public void Dispose()
    {
        _cts.Cancel();
        try { _worker.Wait(2000); } catch { /* 停机不等待 */ }
        _cts.Dispose();
        _channel.Writer.TryComplete();
    }
}
