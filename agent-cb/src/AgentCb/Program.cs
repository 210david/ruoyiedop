using System.Text;
using AgentCb.Config;
using AgentCb.Ui;
using AgentCb.Util;

namespace AgentCb;

/// <summary>
/// 中博塑料称重打标 本地工位 Agent 入口（方案 §9：.NET 8 WinForms，单工位单实例）。
/// <para>硬边界（同方案 §9，写死在本文件注释中）：</para>
/// <para>· Agent 不连业务库、不做判定逻辑、不存标准值——判定/授权全部来自后端；</para>
/// <para>· 掉线时只缓存原始称重记录，绝不本地打印合格证；</para>
/// <para>· 时间以服务器时间为准（开机先 heartbeat 拿 serverTime）。</para>
/// </summary>
internal static class Program
{
    [STAThread]
    private static int Main(string[] args)
    {
        ApplicationConfiguration.Initialize();
        // 注册 GB18030 编码提供程序：TSPL 模板含中文时 PrintQueue 需要（ZPL 走 ASCII/^CI）
        Encoding.RegisterProvider(CodePagesEncodingProvider.Instance);

        // --smoke：无界面冒烟测试（模拟秤三档判定 → 后端真实链路），PoC 前无硬件环境联调用
        if (args.Contains("--smoke"))
        {
            AppConfig smokeConfig;
            try
            {
                smokeConfig = AppConfig.Load(Path.Combine(AppContext.BaseDirectory, "appsettings.json"));
            }
            catch (Exception ex)
            {
                Console.WriteLine("配置加载失败: " + ex.Message);
                return 1;
            }
            return Smoke.SmokeRunner.RunAsync(smokeConfig).GetAwaiter().GetResult();
        }

        // 单工位单实例（方案 §9）：进程级互斥体，重复启动直接退出
        using var mutex = new Mutex(true, "AgentCb_Zhongbo_Scale_Print_SingleInstance", out var isNewInstance);
        if (!isNewInstance)
        {
            MessageBox.Show(
                "AgentCb 已在运行（单工位单实例）。\n\n" +
                "主窗口可能已最小化到屏幕右下角任务栏托盘：\n" +
                "· 点击任务栏右下角的 ^（显示隐藏的图标）展开查找\n" +
                "· 双击该图标即可打开工位屏\n" +
                "· 若想让它常驻显示：右键任务栏 → 任务栏设置 → 其他系统托盘图标 → 将 AgentCb 设为显示",
                "AgentCb 已在运行", MessageBoxButtons.OK, MessageBoxIcon.Information);
            return 0;
        }

        // 全局异常兜底：记录日志但不退出主程序（任务要求：异常处理不崩溃主程序）
        AppDomain.CurrentDomain.UnhandledException += (_, e) =>
            Log.Error("未处理异常: " + e.ExceptionObject);
        Application.ThreadException += (_, e) =>
            Log.Error("UI 线程异常: " + e.Exception.Message);
        Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);

        // 配置加载：失败弹窗明确提示（不用默认值静默启动，避免带错 Key/地址上线）
        AppConfig config;
        try
        {
            config = AppConfig.Load(Path.Combine(AppContext.BaseDirectory, "appsettings.json"));
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "配置加载失败:\n\n" + ex.Message +
                "\n\n请复制 appsettings.template.json 为 appsettings.json 并按现场填写。",
                "AgentCb 启动失败", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }

        Log.Info($"AgentCb 启动 deviceCode={config.DeviceCode} server={config.ServerBaseUrl}");
        Application.Run(new MainForm(config));
        Log.Info("AgentCb 退出");
        return 0;
    }
}
