using System.Diagnostics;
using AgentCb.Util;

namespace AgentCb;

/// <summary>
/// 看门狗（任务模块要求 9 / 方案 §9）：检测主进程（UI 线程）假死后重启自身。
/// <para>机制：UI 定时器每 200ms 调 <see cref="Ping"/> 喂狗；看门狗线程每 5s 检查，
/// 超过 <see cref="KeepAliveTimeout"/> 未喂狗视为假死 → 记日志、启动自身新实例、退出当前进程。</para>
/// <para><b>已知局限（README 同步注明）</b>：进程内看门狗无法捕获进程崩溃/被杀
/// ——整机看护请配合 Windows 计划任务（shell:startup 快捷方式 + 失败重启）或外部看门狗进程。</para>
/// </summary>
public sealed class Watchdog : IDisposable
{
    private const int CheckIntervalMs = 5000;
    private static readonly TimeSpan KeepAliveTimeout = TimeSpan.FromSeconds(30);

    private long _lastPingTick;      // Environment.TickCount64（由 Ping 更新）
    private Thread? _thread;
    private volatile bool _stop;

    public void Start()
    {
        _thread = new Thread(ThreadProc) { IsBackground = true, Name = "WatchdogThread" };
        _thread.Start();
        Ping();
    }

    /// <summary>喂狗（UI 定时器每轮调用；UI 线程假死时定时器停摆 → 停止喂狗）。</summary>
    public void Ping() => Volatile.Write(ref _lastPingTick, Environment.TickCount64);

    private void ThreadProc()
    {
        while (!_stop)
        {
            Thread.Sleep(CheckIntervalMs);
            var elapsed = TimeSpan.FromMilliseconds(Environment.TickCount64 - Volatile.Read(ref _lastPingTick));
            if (elapsed <= KeepAliveTimeout) continue;

            // UI 假死（卡死/死锁）：重启自身。新实例受单实例互斥体约束前，本进程需先退出。
            Log.Error($"看门狗: UI 无响应 {elapsed.TotalSeconds:0}s，重启自身");
            try
            {
                if (!string.IsNullOrEmpty(Environment.ProcessPath))
                {
                    Process.Start(new ProcessStartInfo(Environment.ProcessPath)
                    {
                        UseShellExecute = true,
                        WorkingDirectory = AppContext.BaseDirectory
                    });
                }
            }
            catch (Exception ex)
            {
                Log.Error("看门狗拉起新实例失败: " + ex.Message);
            }
            Environment.Exit(2); // 退出码 2 = 看门狗重启
        }
    }

    public void Dispose()
    {
        _stop = true;
        try { _thread?.Join(1000); } catch { }
    }
}
