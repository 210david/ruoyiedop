namespace AgentCb.Util;

/// <summary>
/// 极简文件日志（按天滚动，logs\agent-yyyyMMdd.log）。
/// 供串口/网络异常留痕与看门狗假死记录（方案 §10 风险 2/5）；所有异常路径静默失败，不影响主流程。
/// </summary>
public static class Log
{
    private static readonly object Gate = new();

    /// <summary>日志落盘同时抛出给 UI 日志框（订阅方须自行切回 UI 线程）。</summary>
    public static event Action<string>? Logged;

    public static void Info(string msg) => Write("INFO ", msg);
    public static void Error(string msg) => Write("ERROR", msg);

    private static void Write(string level, string msg)
    {
        var line = $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} [{level}] {msg}";
        try
        {
            lock (Gate)
            {
                var dir = Path.Combine(AppContext.BaseDirectory, "logs");
                Directory.CreateDirectory(dir);
                File.AppendAllText(
                    Path.Combine(dir, $"agent-{DateTime.Now:yyyyMMdd}.log"),
                    line + Environment.NewLine);
            }
        }
        catch
        {
            // 日志失败不影响主程序（磁盘满/权限等）
        }
        Logged?.Invoke(msg);
    }
}
