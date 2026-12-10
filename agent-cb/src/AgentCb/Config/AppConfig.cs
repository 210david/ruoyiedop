using System.Text.Json;

namespace AgentCb.Config;

/// <summary>
/// Agent 本地配置（方案 §9 Config 模块 / 任务模块要求 1）。
/// 只含设备连接与后端地址，<b>不含任何标准值/判定参数</b>——
/// 硬边界：Agent 不连业务库、不做判定逻辑、不存标准值，判定/授权全部来自后端。
/// </summary>
public sealed class AppConfig
{
    /// <summary>后端地址，如 http://192.168.1.10:8080（OpenMesController 所在站点）。</summary>
    public string ServerBaseUrl { get; set; } = "";

    /// <summary>OpenApiApp 下发的工位 Key（一工位一 Key，随 X-API-Key 头发送，方案 §2）。</summary>
    public string ApiKey { get; set; } = "";

    /// <summary>工位设备码；后端经 mms_device.resource_id 定位本机台派工单（方案 §9 交互）。</summary>
    public string DeviceCode { get; set; } = "";

    /// <summary>秤串口（IND231/236 COM1 RS-232，方案 §3.1）。</summary>
    public string ScalePort { get; set; } = "COM1";

    /// <summary>秤波特率，默认 9600（8N1，手册 30095474）。</summary>
    public int ScaleBaud { get; set; } = 9600;

    /// <summary>sics_mt（SICS level0/1 命令，主路径）| continuous（纯连续输出帧）。</summary>
    public string ScaleProtocol { get; set; } = "sics_mt";

    /// <summary>模拟模式毛重序列（kg，逗号分隔循环取值），ScaleProtocol=mock 时生效。</summary>
    public string MockWeights { get; set; } = "7.52,8.25,7.65";

    /// <summary>模拟打印：true 时 PrintQueue 不走 TCP，直接模拟打印成功（PoC 前无打印机环境）。</summary>
    public bool MockPrint { get; set; } = false;

    /// <summary>iT4X 打印机 IP（网口直连，方案 §13.1 确认项 5）。</summary>
    public string PrinterIp { get; set; } = "";

    /// <summary>打印机 RAW 端口，默认 9100。</summary>
    public int PrinterPort { get; set; } = 9100;

    /// <summary>标签语言，统一 zpl2（方案 §8 模板语言红线；tspl 仅作预留）。</summary>
    public string PrinterLang { get; set; } = "zpl2";

    /// <summary>心跳间隔秒数；开机首跳即取 serverTime 对时（方案 §6.1）。</summary>
    public int HeartbeatIntervalSec { get; set; } = 30;

    /// <summary>断网称重记录缓存目录（相对 exe 目录或绝对路径）。</summary>
    public string OfflineQueueDir { get; set; } = "queue";
    /// <summary>配置文件路径（Load 时记录，设置窗口保存用）。</summary>
    public string? ConfigPath { get; set; }

    /// <summary>
    /// 从 appsettings.json 加载；文件缺失或校验失败抛异常（由 Program 弹窗提示，不静默用默认值）。
    /// </summary>
    public static AppConfig Load(string path)
    {
        if (!File.Exists(path))
            throw new FileNotFoundException(
                $"缺少配置文件 {path}。请复制 appsettings.template.json 为 appsettings.json 并按现场填写。");
        var opts = new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true,
            ReadCommentHandling = JsonCommentHandling.Skip,
            AllowTrailingCommas = true
        };
        var cfg = JsonSerializer.Deserialize<AppConfig>(File.ReadAllText(path), opts) ?? new AppConfig();
        cfg.ConfigPath = path;
        cfg.Validate();
        return cfg;
    }

    private void Validate()
    {
        var errs = new List<string>();
        if (string.IsNullOrWhiteSpace(ServerBaseUrl)) errs.Add("ServerBaseUrl 未配置（后端地址）");
        if (string.IsNullOrWhiteSpace(ApiKey) || ApiKey.Contains("请替换"))
            errs.Add("ApiKey 未配置（OpenApiApp 下发的工位 Key）");
        if (string.IsNullOrWhiteSpace(DeviceCode)) errs.Add("DeviceCode 未配置（工位设备码）");
        if (ScaleBaud <= 0) ScaleBaud = 9600;
        if (ScaleProtocol is not ("sics_mt" or "continuous" or "mock"))
            errs.Add("ScaleProtocol 只能是 sics_mt / continuous / mock（模拟）");
        if (!MockPrint && string.IsNullOrWhiteSpace(PrinterIp)) errs.Add("PrinterIp 未配置（打印机 IP）；无打印机环境可设 MockPrint=true");
        if (PrinterPort <= 0) PrinterPort = 9100;
        if (PrinterLang is not ("zpl2" or "tspl"))
            errs.Add("PrinterLang 只能是 zpl2 或 tspl（本期统一 ZPL II，方案 §8）");
        if (HeartbeatIntervalSec <= 0) HeartbeatIntervalSec = 30;
        if (string.IsNullOrWhiteSpace(OfflineQueueDir)) OfflineQueueDir = "queue";
        if (errs.Count > 0)
            throw new InvalidOperationException("配置校验失败:\n  - " + string.Join("\n  - ", errs));
    }
}
