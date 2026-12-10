using AgentCb.Api;
using AgentCb.Config;
using AgentCb.Offline;
using AgentCb.Print;
using AgentCb.Scale;
using AgentCb.Util;
using AgentCb.Worker;

namespace AgentCb.Ui;

/// <summary>
/// 工位屏主窗口 + 托盘（方案 §9 TrayUI）。深色大屏主题，TableLayoutPanel 百分比自适应（最大化等比缩放）。
/// 硬边界：Agent 不做判定/不连业务库；时间以服务器时间为准；掉线只缓存原始称重记录。
/// </summary>
public sealed class MainForm : Form
{
    private static readonly Color ColorDynamic = Color.FromArgb(230, 162, 60);
    private static readonly Color ColorStable = Color.FromArgb(103, 194, 58);
    private static readonly Color ThemeBg = Color.FromArgb(16, 24, 43);
    private static readonly Color ThemeCard = Color.FromArgb(26, 36, 64);
    private static readonly Color ThemeText = Color.FromArgb(200, 211, 232);
    private static readonly Color ThemeSub = Color.FromArgb(127, 141, 176);
    private static readonly Color ThemeRed = Color.FromArgb(245, 108, 108);
    private static readonly Color ThemeBlue = Color.FromArgb(64, 158, 255);

    private readonly AppConfig _config;
    private readonly OpenApiClient _api;
    private readonly OfflineStore _offline;
    private readonly PrintQueue _printQueue;
    private readonly HeartbeatWorker _heartbeat;
    private readonly OfflineSyncWorker _sync;
    private readonly IScaleDriver _scale;
    private readonly Watchdog _watchdog;

    private AgentTaskResponse? _currentTask;
    private volatile ScaleReading? _latestReading;
    private volatile bool _submitting;
    private bool _scaleTimeSynced;
    private bool _realExit;
    private volatile bool _taskLoadFailed;
    private int _retryTicks;

    private readonly Label _lblOrderNo = new();
    private readonly Label _lblOrderMeta = new();
    private readonly Label _lblNominal = new();
    private readonly Label _lblNominalSub = new();
    private readonly Label _lblWeight = new();
    private readonly Label _lblResult = new();
    private readonly Label _lblPrint = new();
    private readonly Label _lblStatus = new();
    private readonly DataGridView _gridToday = new();
    private readonly Label _statWeighed = new();
    private readonly Label _statQualified = new();
    private readonly Label _statWarn = new();
    private readonly Label _statReject = new();
    private readonly Label _statRate = new();
    private readonly Button _btnLog = new();
    private LogWindow? _logWindow;
    private int _todayTicks;
    private readonly Button _btnPrint = new();
    private string? _pendingRollCode;
    private readonly System.Windows.Forms.Timer _uiTimer = new();
    private readonly NotifyIcon _tray = new();
    private readonly ContextMenuStrip _trayMenu = new();

    public MainForm(AppConfig config)
    {
        _config = config;
        _api = new OpenApiClient(config);
        _offline = new OfflineStore(config.OfflineQueueDir);
        if (string.Equals(config.ScaleProtocol, "mock", StringComparison.OrdinalIgnoreCase))
            _scale = new MockScaleDriver(config.MockWeights);
        else
            _scale = new SicsScaleDriver(config.ScalePort, config.ScaleBaud, config.ScaleProtocol);
        _printQueue = new PrintQueue(config.PrinterIp, config.PrinterPort, OnPrintReceiptAsync, config.MockPrint);
        _heartbeat = new HeartbeatWorker(_api, TimeSpan.FromSeconds(config.HeartbeatIntervalSec));
        _sync = new OfflineSyncWorker(_api, _offline);
        _watchdog = new Watchdog();

        LoadAppIcon();
        BuildUi();
        BuildTray();

        _uiTimer.Interval = 200;
        _uiTimer.Tick += OnUiTimerTick;
        _uiTimer.Start();

        Load += OnFormLoadAsync;
        FormClosing += OnFormClosing;
        FormClosed += OnFormClosed;
        Resize += OnResizeToTray;
    }

    /// <summary>应用图标（exe/窗体/托盘统一）：内嵌资源优先，失败回退 exe 内嵌图标。</summary>
    private void LoadAppIcon()
    {
        try
        {
            var asm = typeof(MainForm).Assembly;
            var name = asm.GetManifestResourceNames()
                .FirstOrDefault(n => n.EndsWith(".app.ico", StringComparison.OrdinalIgnoreCase));
            Icon? ico = null;
            if (name != null)
            {
                using var res = asm.GetManifestResourceStream(name);
                using var ms = new MemoryStream();
                res.CopyTo(ms);
                ms.Position = 0;
                ico = new Icon(ms);
                Log.Info("托盘图标加载: " + name);
            }
            if (ico == null)
            {
                ico = Icon.ExtractAssociatedIcon(Application.ExecutablePath); // exe 自带新图标兜底
                Log.Info("托盘图标加载: exe-embedded");
            }
            if (ico != null)
            {
                Icon = ico;
                _tray.Icon = ico;
            }
        }
        catch (Exception ex) { Log.Error("加载应用图标失败: " + ex.Message); }
    }

    private static Label SectionTitle(string text) => new()
    {
        Text = text, ForeColor = ThemeSub, Font = new Font("微软雅黑", 9F),
        AutoSize = true, Margin = new Padding(6, 8, 3, 2)
    };

    private static Panel Card() => new()
    {
        BackColor = ThemeCard, Dock = DockStyle.Fill,
        Padding = new Padding(14, 8, 14, 8), Margin = new Padding(10, 4, 10, 4)
    };

    private void BuildUi()
    {
        Text = "中博塑料称重打标 Agent — " + _config.DeviceCode;
        ClientSize = new Size(1280, 800);
        MinimumSize = new Size(1000, 640);
        StartPosition = FormStartPosition.CenterScreen;
        Font = new Font("微软雅黑", 10F);
        BackColor = ThemeBg;
        ForeColor = ThemeText;

        var root = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeBg };
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 118F));
        root.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));
        root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        root.Controls.Add(BuildStatsBar(), 0, 0);
        root.Controls.Add(BuildMainZone(), 0, 1);
        root.Controls.Add(BuildStatusBar(), 0, 2);
        Controls.Add(root);
        KeyPreview = true;

        Log.Logged += OnLog;
    }

    /// <summary>顶部统计条：5 张看板卡（数据随心跳刷新）。</summary>
    private Control BuildStatsBar()
    {
        var bar = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeBg, Margin = new Padding(0) };
        for (int i = 0; i < 5; i++) bar.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 20F));
        bar.Controls.Add(BuildStatCard(_statWeighed, "今日称重", "卷", ThemeBlue), 0, 0);
        bar.Controls.Add(BuildStatCard(_statQualified, "合格", "卷", ColorStable), 1, 0);
        bar.Controls.Add(BuildStatCard(_statWarn, "超内控待复检", "卷", ColorDynamic), 2, 0);
        bar.Controls.Add(BuildStatCard(_statReject, "不合格禁打", "卷", ThemeRed), 3, 0);
        bar.Controls.Add(BuildStatCard(_statRate, "一次合格率", "%", ThemeBlue), 4, 0);
        return bar;
    }

    private Panel BuildStatCard(Label value, string title, string unit, Color accent)
    {
        var card = new Panel { Dock = DockStyle.Fill, BackColor = ThemeCard, Margin = new Padding(8, 8, 8, 4), Padding = new Padding(12, 8, 12, 8) };
        var grid = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeCard };
        grid.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        grid.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));
        grid.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        var t = new Label { Text = title, ForeColor = ThemeSub, Font = new Font("微软雅黑", 9F), Dock = DockStyle.Fill, AutoSize = true };
        value.Text = "0";
        value.ForeColor = accent;
        value.Font = new Font("Arial", 26F, FontStyle.Bold);
        value.Dock = DockStyle.Fill;
        value.TextAlign = ContentAlignment.MiddleLeft;
        var u = new Label { Text = unit, ForeColor = ThemeSub, Font = new Font("微软雅黑", 8F), Dock = DockStyle.Fill, AutoSize = true };
        grid.Controls.Add(t, 0, 0);
        grid.Controls.Add(value, 0, 1);
        grid.Controls.Add(u, 0, 2);
        card.Controls.Add(grid);
        card.Paint += (_, e) => e.Graphics.DrawLine(new Pen(accent, 3), card.ClientRectangle.Left, card.ClientRectangle.Top + 1, card.ClientRectangle.Left, card.ClientRectangle.Bottom - 1);
        return card;
    }

    /// <summary>中部主区：左操作区（工单/称重）+ 右今日记录表。</summary>
    private Control BuildMainZone()
    {
        var zone = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeBg };
        zone.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 58F));
        zone.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 42F));
        zone.Controls.Add(BuildLeftPanel(), 0, 0);
        zone.Controls.Add(BuildTodayPanel(), 1, 0);
        return zone;
    }

    /// <summary>今日称重记录表（替代独立大屏的记录列表）。</summary>
    private Control BuildTodayPanel()
    {
        var panel = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeBg };
        panel.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        panel.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));
        var head = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeBg, Margin = new Padding(0) };
        head.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100F));
        head.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
        head.Controls.Add(SectionTitle("今日称重记录"), 0, 0);
        _btnLog.Text = "运行日志";
        _btnLog.Font = new Font("微软雅黑", 9F);
        _btnLog.ForeColor = ThemeText;
        _btnLog.BackColor = ThemeCard;
        _btnLog.FlatStyle = FlatStyle.Flat;
        _btnLog.FlatAppearance.BorderSize = 0;
        _btnLog.Size = new Size(96, 28);
        _btnLog.Margin = new Padding(4, 4, 10, 2);
        _btnLog.Cursor = Cursors.Hand;
        _btnLog.Click += (_, _) => ShowLogWindow();
        head.Controls.Add(_btnLog, 1, 0);
        panel.Controls.Add(head, 0, 0);

        var card = Card();
        _gridToday.Dock = DockStyle.Fill;
        _gridToday.BackgroundColor = ThemeCard;
        _gridToday.BorderStyle = BorderStyle.None;
        _gridToday.RowHeadersVisible = false;
        _gridToday.AllowUserToAddRows = false;
        _gridToday.AllowUserToResizeRows = false;
        _gridToday.ReadOnly = true;
        _gridToday.MultiSelect = false;
        _gridToday.SelectionMode = DataGridViewSelectionMode.FullRowSelect;
        _gridToday.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill;
        _gridToday.ColumnHeadersDefaultCellStyle.BackColor = ThemeCard;
        _gridToday.ColumnHeadersDefaultCellStyle.ForeColor = ThemeSub;
        _gridToday.EnableHeadersVisualStyles = false;
        _gridToday.DefaultCellStyle.BackColor = ThemeCard;
        _gridToday.DefaultCellStyle.ForeColor = ThemeText;
        _gridToday.DefaultCellStyle.SelectionBackColor = Color.FromArgb(40, 60, 100);
        _gridToday.DefaultCellStyle.SelectionForeColor = Color.White;
        _gridToday.Columns.Add("colRoll", "卷码");
        _gridToday.Columns.Add("colNet", "净重kg");
        _gridToday.Columns.Add("colJudge", "判定");
        _gridToday.Columns.Add("colPrint", "打印");
        _gridToday.Columns.Add("colTime", "称重时间");
        _gridToday.Columns["colRoll"].FillWeight = 30;
        _gridToday.Columns["colNet"].FillWeight = 14;
        _gridToday.Columns["colJudge"].FillWeight = 14;
        _gridToday.Columns["colPrint"].FillWeight = 14;
        _gridToday.Columns["colTime"].FillWeight = 28;
        card.Controls.Add(_gridToday);
        panel.Controls.Add(card, 0, 1);
        return panel;
    }

    /// <summary>底部状态栏：状态文本 + 运行日志按钮移除后保持纯文本。</summary>
    private Control BuildStatusBar()
    {
        var bar = new Panel { Dock = DockStyle.Fill, BackColor = ThemeBg, Height = 34, Margin = new Padding(10, 0, 10, 4) };
        _lblStatus.Dock = DockStyle.Fill;
        _lblStatus.ForeColor = ThemeText;
        _lblStatus.Text = "状态：初始化…";
        _lblStatus.Margin = new Padding(10, 0, 10, 4);
        bar.Controls.Add(_lblStatus);
        return bar;
    }


    private Control BuildLeftPanel()
    {
        var left = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeBg };
        left.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100F));
        left.RowStyles.Add(new RowStyle(SizeType.Percent, 34F));
        left.RowStyles.Add(new RowStyle(SizeType.Percent, 44F));
        left.RowStyles.Add(new RowStyle(SizeType.AutoSize));

        var orderCard = Card();
        var orderGrid = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeCard };
        orderGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 64F));
        orderGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 36F));
        var title = SectionTitle("当前工单（零选择只确认 · 规格与标称净重强制防呆）");
        title.Dock = DockStyle.Fill;
        orderGrid.Controls.Add(title, 0, 0);
        orderGrid.SetColumnSpan(title, 2);
        _lblOrderNo.ForeColor = Color.White;
        _lblOrderNo.Font = new Font("微软雅黑", 15F, FontStyle.Bold);
        _lblOrderNo.Dock = DockStyle.Fill;
        _lblOrderNo.Text = "启动中…";
        orderGrid.Controls.Add(_lblOrderNo, 0, 1);
        var nominalGrid = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeCard };
        nominalGrid.RowStyles.Add(new RowStyle(SizeType.Percent, 62F));
        nominalGrid.RowStyles.Add(new RowStyle(SizeType.Percent, 38F));
        _lblNominal.ForeColor = ThemeBlue;
        _lblNominal.Font = new Font("微软雅黑", 22F, FontStyle.Bold);
        _lblNominal.TextAlign = ContentAlignment.MiddleCenter;
        _lblNominal.Dock = DockStyle.Fill;
        _lblNominal.Text = "—";
        _lblNominalSub.ForeColor = ThemeSub;
        _lblNominalSub.TextAlign = ContentAlignment.MiddleCenter;
        _lblNominalSub.Dock = DockStyle.Fill;
        _lblNominalSub.Text = "标称净重 kg";
        nominalGrid.Controls.Add(_lblNominal, 0, 0);
        nominalGrid.Controls.Add(_lblNominalSub, 0, 1);
        orderGrid.Controls.Add(nominalGrid, 1, 1);
        _lblOrderMeta.ForeColor = ThemeText;
        _lblOrderMeta.Dock = DockStyle.Fill;
        _lblOrderMeta.Text = "正在获取称重任务…";
        orderGrid.Controls.Add(_lblOrderMeta, 0, 2);
        orderGrid.SetColumnSpan(_lblOrderMeta, 2);
        orderGrid.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        orderGrid.RowStyles.Add(new RowStyle(SizeType.Percent, 55F));
        orderGrid.RowStyles.Add(new RowStyle(SizeType.Percent, 45F));
        orderCard.Controls.Add(orderGrid);
        left.Controls.Add(orderCard, 0, 0);

        var weightCard = Card();
        var weightGrid = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeCard };
        weightGrid.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        weightGrid.RowStyles.Add(new RowStyle(SizeType.Percent, 64F));
        weightGrid.RowStyles.Add(new RowStyle(SizeType.Percent, 36F));
        weightGrid.Controls.Add(SectionTitle("实时净重 kg（动态=橙 / 稳态=绿；动态重量不上传不判定）"), 0, 0);
        _lblWeight.Dock = DockStyle.Fill;
        _lblWeight.BackColor = ThemeCard;
        _lblWeight.Font = new Font("Arial", 72F, FontStyle.Bold);
        _lblWeight.TextAlign = ContentAlignment.MiddleCenter;
        _lblWeight.ForeColor = ColorStable;
        _lblWeight.Text = "--";
        weightGrid.Controls.Add(_lblWeight, 0, 1);
        var judgeRow = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = ThemeCard };
        judgeRow.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100F));
        judgeRow.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
        _lblResult.Dock = DockStyle.Fill;
        _lblResult.Font = new Font("微软雅黑", 14F, FontStyle.Bold);
        _lblResult.TextAlign = ContentAlignment.MiddleCenter;
        _lblResult.ForeColor = ThemeText;
        _lblResult.Text = "等待确认工单";
        judgeRow.Controls.Add(_lblResult, 0, 0);
        // 打印按钮：合格亮起可点 / 不合格灰色禁用（授权校验仍在后端）
        _btnPrint.Text = "打印合格证";
        _btnPrint.Font = new Font("微软雅黑", 12F, FontStyle.Bold);
        _btnPrint.Enabled = false;
        _btnPrint.BackColor = Color.FromArgb(64, 72, 96);
        _btnPrint.ForeColor = ThemeSub;
        _btnPrint.FlatStyle = FlatStyle.Flat;
        _btnPrint.FlatAppearance.BorderSize = 0;
        _btnPrint.Size = new Size(190, 56);
        _btnPrint.Margin = new Padding(8, 2, 2, 2);
        _btnPrint.Anchor = AnchorStyles.Top;
        _btnPrint.Click += (_, _) => _ = RunSafeAsync(DoPrintAsync);
        judgeRow.Controls.Add(_btnPrint, 1, 0);
        weightGrid.Controls.Add(judgeRow, 0, 2);
        weightCard.Controls.Add(weightGrid);
        left.Controls.Add(weightCard, 0, 1);

        _lblPrint.Dock = DockStyle.Fill;
        _lblPrint.ForeColor = ThemeText;
        _lblPrint.Text = "打印状态：—";
        _lblPrint.Margin = new Padding(10, 4, 10, 2);
        left.Controls.Add(_lblPrint, 0, 2);
        return left;
    }

    private void SetOrderInfo(AgentTaskCandidate t)
    {
        string spec = string.IsNullOrWhiteSpace(t.Spec) ? (string.IsNullOrWhiteSpace(t.SpecModel) ? "-" : t.SpecModel) : t.Spec;
        string tpl = string.IsNullOrWhiteSpace(t.LabelTemplateVersion) ? "-" : t.LabelTemplateVersion;
        decimal nominal = t.NominalNetWeight > 0 ? t.NominalNetWeight : (t.TargetVal ?? 0);
        string material = string.IsNullOrWhiteSpace(t.MaterialName) ? "-" : t.MaterialName;
        _lblOrderNo.Text = t.WorkOrderNo;
        string planText = t.PlanQty.HasValue && t.PlanQty > 0
            ? $"进度：已称 {t.RolledQty} / 计划 {t.PlanQty:0} 卷"
            : $"已称 {t.RolledQty} 卷";
        bool overPlan = t.PlanQty.HasValue && t.PlanQty > 0 && t.RolledQty >= (int)t.PlanQty;
        if (overPlan) planText += "  ⚠ 已达计划量";
        _lblOrderMeta.Text =
            $"物料：{material}    {planText}\n" +
            $"规格：{spec}\n" +
            $"公差：{t.ValMin:0.##} ~ {t.ValMax:0.##} kg　　皮重(自动预置)：{t.TareWeight:0.###} kg\n" +
            $"标签模板：{tpl}";
        _lblOrderMeta.ForeColor = overPlan ? ColorDynamic : ThemeText;
        _lblNominal.Text = nominal.ToString("0.##");
    }

    private void BuildTray()
    {
        _tray.Text = "中博称重打标 Agent";
        if (_tray.Icon == null) _tray.Icon = SystemIcons.Application; // 兜底：资源加载失败也保证托盘可见
        _tray.Visible = true;
        _tray.DoubleClick += (_, _) => ShowAndRestore();
        _tray.Click += (_, _) => ShowAndRestore(); // 左键单击也唤出窗口（不只双击）
        _trayMenu.Items.Add("打开窗口", null, (_, _) => ShowAndRestore());
        _trayMenu.Items.Add("服务器设置…", null, (_, _) => ShowServerSettings());
        _trayMenu.Items.Add(new ToolStripSeparator());
        _trayMenu.Items.Add("退出", null, (_, _) => { _realExit = true; Close(); });
        _tray.ContextMenuStrip = _trayMenu;
    }

    private void OnResizeToTray(object? sender, EventArgs e)
    {
        if (WindowState == FormWindowState.Minimized) Hide();
    }

    private void OnFormClosing(object? sender, FormClosingEventArgs e)
    {
        if (_realExit || e.CloseReason != CloseReason.UserClosing) return;
        e.Cancel = true;
        Hide();
        WindowState = FormWindowState.Minimized;
    }

    private void ShowAndRestore()
    {
        Show();
        WindowState = FormWindowState.Normal;
        Activate();
    }
    private void ShowServerSettings()
    {
        using var dlg = new ServerSettingsForm(_config);
        if (dlg.ShowDialog(this) != DialogResult.OK) return;
        try
        {
            dlg.SaveTo(_config.ConfigPath ?? Path.Combine(AppContext.BaseDirectory, "appsettings.json"));
            MessageBox.Show(this,
                "配置已保存到 appsettings.json。\n\n请关闭并重新打开 Agent 使新服务器地址生效。",
                "设置已保存", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }
        catch (Exception ex)
        {
            MessageBox.Show(this, "保存失败：\n" + ex.Message, "错误",
                MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }

    /// <summary>
    /// 服务器设置窗口（托盘右键 → 服务器设置）：改服务器地址/工位 Key/工位编码，
    /// 保存写回 appsettings.json 并提示重启生效——现场换服务器不用重新编译。
    /// </summary>
    private sealed class ServerSettingsForm : Form
    {
        private readonly TextBox _txtServer = new();
        private readonly TextBox _txtKey = new();
        private readonly TextBox _txtDevice = new();

        public ServerSettingsForm(AppConfig config)
        {
            Text = "服务器设置";
            FormBorderStyle = FormBorderStyle.FixedDialog;
            StartPosition = FormStartPosition.CenterParent;
            MaximizeBox = false;
            MinimizeBox = false;
            ShowInTaskbar = false;
            Font = new Font("微软雅黑", 10F);
            BackColor = ThemeBg;
            ForeColor = ThemeText;
            DoubleBuffered = true;

            // ---- 顶部标题条：蓝色强调竖条 + 大标题 + 副标题 ----
            var header = new Panel
            {
                Dock = DockStyle.Top, Height = 74, BackColor = ThemeCard
            };
            var accent = new Panel { Bounds = new Rectangle(0, 12, 5, 50), BackColor = ThemeBlue };
            var title = new Label
            {
                Text = "连接设置",
                Font = new Font("微软雅黑", 14F, FontStyle.Bold),
                ForeColor = Color.White,
                Bounds = new Rectangle(22, 10, 300, 30),
                TextAlign = ContentAlignment.MiddleLeft
            };
            var subtitle = new Label
            {
                Text = "修改服务器地址 / 工位身份，保存后重启 Agent 生效",
                Font = new Font("微软雅黑", 8.5F),
                ForeColor = ThemeSub,
                Bounds = new Rectangle(24, 42, 420, 22)
            };
            header.Controls.AddRange(new Control[] { accent, title, subtitle });

            // ---- 表单区 ----
            var form = new Panel
            {
                Bounds = new Rectangle(28, 96, 444, 276),
                BackColor = ThemeBg
            };
            var f1 = FieldLabel("服务器地址", 0, "例：http://192.168.1.100:87");
            _txtServer = FieldBox(config.ServerBaseUrl, 46, false);
            var f2 = FieldLabel("工位 API Key", 92, "OpenApiApp 下发，一工位一 Key");
            _txtKey = FieldBox(config.ApiKey, 138, false);
            var f3 = FieldLabel("工位编码", 184, "对应设备档案 mms_device.device_code");
            _txtDevice = FieldBox(config.DeviceCode, 230, false);
            form.Controls.AddRange(new Control[] { f1, _txtServer, f2, _txtKey, f3, _txtDevice });

            // ---- 底部：左侧提示 + 右侧按钮 ----
            var footer = new Panel { Dock = DockStyle.Bottom, Height = 76, BackColor = ThemeBg };
            var tip = new Label
            {
                Text = "保存后需关闭并重新打开 Agent\n（地址/Key 在启动时装入）",
                Font = new Font("微软雅黑", 8.5F),
                ForeColor = ThemeSub,
                Bounds = new Rectangle(28, 14, 220, 48)
            };
            var ok = new Button
            {
                Text = "保 存",
                DialogResult = DialogResult.OK,
                Bounds = new Rectangle(250, 16, 104, 44),
                FlatStyle = FlatStyle.Flat, FlatAppearance = { BorderSize = 0 },
                BackColor = ColorStable, ForeColor = Color.White,
                Font = new Font("微软雅黑", 11F, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            var cancel = new Button
            {
                Text = "取 消",
                DialogResult = DialogResult.Cancel,
                Bounds = new Rectangle(368, 16, 104, 44),
                FlatStyle = FlatStyle.Flat, FlatAppearance = { BorderSize = 0 },
                BackColor = Color.FromArgb(45, 52, 70), ForeColor = Color.White,
                Font = new Font("微软雅黑", 11F),
                Cursor = Cursors.Hand
            };
            footer.Controls.AddRange(new Control[] { tip, ok, cancel });

            ok.Click += (_, _) =>
            {
                var url = _txtServer.Text.Trim();
                if (!Uri.TryCreate(url, UriKind.Absolute, out var uri)
                    || (uri.Scheme != "http" && uri.Scheme != "https"))
                {
                    MessageBox.Show(this, "服务器地址格式不正确，应为 http://IP:端口", "校验失败",
                        MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    DialogResult = DialogResult.None;
                    return;
                }
                if (_txtKey.Text.Trim().Length == 0 || _txtDevice.Text.Trim().Length == 0)
                {
                    MessageBox.Show(this, "工位 Key 与工位编码不能为空", "校验失败",
                        MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    DialogResult = DialogResult.None;
                }
            };
            AcceptButton = ok;
            CancelButton = cancel;
            Controls.AddRange(new Control[] { form, header, footer });
            ClientSize = new Size(500, 448);
        }

        /// <summary>字段标签块：主标签 + 说明小字，独立 Panel 避免文字被裁切。</summary>
        private static Panel FieldLabel(string text, int top, string hint)
        {
            var panel = new Panel
            {
                Bounds = new Rectangle(0, top, 444, 40),
                BackColor = ThemeBg
            };
            var main = new Label
            {
                Text = text,
                Font = new Font("微软雅黑", 9.5F),
                ForeColor = ThemeText,
                Bounds = new Rectangle(0, 0, 440, 20)
            };
            var sub = new Label
            {
                Text = hint,
                Font = new Font("微软雅黑", 8F),
                ForeColor = ThemeSub,
                Bounds = new Rectangle(0, 21, 440, 16)
            };
            panel.Controls.Add(main);
            panel.Controls.Add(sub);
            return panel;
        }

        private static TextBox FieldBox(string value, int top, bool _)
        {
            return new TextBox
            {
                Bounds = new Rectangle(0, top, 444, 34),
                BackColor = ThemeCard,
                ForeColor = ThemeText,
                BorderStyle = BorderStyle.FixedSingle,
                Font = new Font("Consolas", 10.5F),
                Text = value
            };
        }

        /// <summary>把窗口里的值写回 appsettings.json（保留其余配置项）。</summary>
        public void SaveTo(string path)
        {
            var opts = new System.Text.Json.JsonSerializerOptions
            {
                WriteIndented = true,
                ReadCommentHandling = System.Text.Json.JsonCommentHandling.Skip,
                AllowTrailingCommas = true,
                Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
            };
            var json = File.ReadAllText(path);
            var dict = System.Text.Json.JsonSerializer.Deserialize<Dictionary<string, System.Text.Json.JsonElement>>(json, opts) ?? new Dictionary<string, System.Text.Json.JsonElement>();
            dict["ServerBaseUrl"] = System.Text.Json.JsonSerializer.SerializeToElement(_txtServer.Text.Trim());
            dict["ApiKey"] = System.Text.Json.JsonSerializer.SerializeToElement(_txtKey.Text.Trim());
            dict["DeviceCode"] = System.Text.Json.JsonSerializer.SerializeToElement(_txtDevice.Text.Trim());
            File.WriteAllText(path, System.Text.Json.JsonSerializer.Serialize(dict, opts));
        }
    }


    // ==================== 启动 / 收尾 ====================

    private async void OnFormLoadAsync(object? sender, EventArgs e)
    {
        try
        {
            _scale.ReadingUpdated += r => _latestReading = r;
            _scale.ErrorOccurred += msg => SafeInvoke(() => AppendLog("秤: " + msg));
            _scale.Connect();
        }
        catch (Exception ex)
        {
            AppendLog("秤连接失败: " + ex.Message);
        }

        _heartbeat.ConnectivityChanged += online => SafeInvoke(() =>
        {
            AppendLog(online ? "服务端恢复在线" : "服务端离线（只缓存原始称重记录，绝不本地打印合格证）");
            if (online)
            {
                _ = RunSafeAsync(() => _sync.FlushAsync(CancellationToken.None));
                if (_currentTask == null)
                {
                    AppendLog("重新获取称重任务…");
                    _ = RunSafeAsync(LoadTaskFlowSafeAsync);
                }
            }
        });
        _heartbeat.ServerTimeSynced += serverUtc => SafeInvoke(() => OnServerTimeAsync(serverUtc));
        _sync.QueueCountChanged += n => SafeInvoke(() => { });

        try
        {
            await _heartbeat.StartAsync();
        }
        catch (Exception ex)
        {
            AppendLog("心跳启动失败: " + ex.Message);
        }
        _sync.Start();

        await RunSafeAsync(LoadTaskFlowSafeAsync);
    }

    private async Task OnServerTimeAsync(DateTime serverUtc)
    {
        if (_scaleTimeSynced) return;
        _scaleTimeSynced = true;
        try
        {
            await _scale.SyncDateTimeAsync(serverUtc);
            AppendLog("已向仪表对时(DAT/TIM)：" + serverUtc.ToLocalTime().ToString("yyyy-MM-dd HH:mm:ss"));
        }
        catch (Exception ex)
        {
            _scaleTimeSynced = false;
            AppendLog("仪表对时失败: " + ex.Message);
        }
    }

    private void OnFormClosed(object? sender, FormClosedEventArgs e)
    {
        _uiTimer.Stop();
        Log.Logged -= OnLog;
        _heartbeat.Dispose();
        _sync.Dispose();
        _printQueue.Dispose();
        _scale.Disconnect();
        _scale.Dispose();
        _watchdog.Dispose();
        _tray.Visible = false;
        _tray.Dispose();
    }

    private decimal _lastAutoPopWeight; // 上次自动弹出时的读数（防同一卷重复弹）

    private void OnUiTimerTick(object? sender, EventArgs e)
    {
        _watchdog.Ping();

        var r = _latestReading;
        if (r != null)
        {
            _lblWeight.Text = r.NetWeight.ToString("0.###");
            _lblWeight.ForeColor = r.IsStable ? ColorStable : ColorDynamic;

            // 放卷上秤自动弹出：出现与上次显著不同的新稳态读数（新卷上秤）→ 自动唤出工位屏
            if (r.IsStable && r.NetWeight > 0.1m && Math.Abs(r.NetWeight - _lastAutoPopWeight) > 0.02m)
            {
                _lastAutoPopWeight = r.NetWeight;
                if (!Visible || WindowState == FormWindowState.Minimized)
                {
                    ShowAndRestore();
                    TopMost = true;  // 短暂置顶抢回焦点
                    TopMost = false;
                }
                if (_currentTask?.Current != null && !_submitting && _pendingRollCode == null)
                    SetResult($"检测到新放卷上秤（{r.NetWeight:0.##} kg），请按 F2 称重提交", ThemeBlue);
            }
        }

        _lblStatus.Text =
            $"服务端:{(_heartbeat.IsOnline ? "在线" : "离线")}    " +
            $"秤:{(_scale.IsConnected ? "已连接" : "未连接")}    " +
            $"离线队列:{_offline.Count} 卷    " +
            $"服务器时间:{_heartbeat.ServerTimeUtc.ToLocalTime():HH:mm:ss}";
        _lblStatus.ForeColor = _heartbeat.IsOnline ? ColorStable : ThemeRed;

        // 工位屏看板：每 10 秒拉一次今日统计+记录（心跳间隔内的补充刷新）
        if (_heartbeat.IsOnline)
        {
            _todayTicks++;
            if (_todayTicks >= 50)
            {
                _todayTicks = 0;
                _ = RunSafeAsync(RefreshTodayBoardAsync);
            }
        }

        // 定时兜底：任务加载失败且服务端在线 → 每 10 秒自动重试一次
        if (_taskLoadFailed && _heartbeat.IsOnline && _currentTask == null)
        {
            _retryTicks++;
            if (_retryTicks >= 50)
            {
                _retryTicks = 0;
                _ = RunSafeAsync(LoadTaskFlowSafeAsync);
            }
        }
    }

    private void SafeInvoke(Action action)
    {
        try
        {
            if (IsHandleCreated) BeginInvoke(action);
        }
        catch (ObjectDisposedException) { }
    }

    private void AppendLog(string msg) => Log.Info(msg);

    private void OnLog(string msg) => SafeInvoke(() =>
    {
        if (_logWindow != null && !_logWindow.IsDisposed)
        {
            _logWindow.AppendLog($"{DateTime.Now:HH:mm:ss} {msg}");
        }
    });

    /// <summary>运行日志独立窗口（点按钮打开，主界面不再常驻日志）。</summary>
    private void ShowLogWindow()
    {
        if (_logWindow == null || _logWindow.IsDisposed)
        {
            // 日志窗口获得焦点时 F2/F5 转发回主界面，不再吞热键
            _logWindow = new LogWindow(
                () => _ = RunSafeAsync(DoSubmitWeightAsync),
                () => _ = RunSafeAsync(DoChangeWorkOrderAsync));
            _logWindow.Show(this);
        }
        else
        {
            _logWindow.Activate();
        }
    }

    /// <summary>刷新今日看板（统计卡 + 记录表），失败静默（下轮再试）。</summary>
    private async Task RefreshTodayBoardAsync()
    {
        try
        {
            var data = await _api.GetTodayAsync(_config.DeviceCode);
            SafeInvoke(() =>
            {
                int GetInt(string k)
                    => data.TryGetProperty(k, out var v) && v.TryGetInt32(out var n) ? n : 0;
                _statWeighed.Text = GetInt("weighed").ToString();
                _statQualified.Text = GetInt("qualified").ToString();
                _statWarn.Text = GetInt("warn").ToString();
                _statReject.Text = GetInt("reject").ToString();
                _statRate.Text = (data.TryGetProperty("qualifiedRate", out var r)
                    && r.TryGetDouble(out var rate) ? rate : 0).ToString("0") + " %";

                if (_gridToday.Rows.Count > 0) _gridToday.Rows.Clear();
                if (data.TryGetProperty("rolls", out var rolls)
                    && rolls.ValueKind == System.Text.Json.JsonValueKind.Array)
                {
                    foreach (var item in rolls.EnumerateArray())
                    {
                        string Get(string k) => item.TryGetProperty(k, out var v) ? v.ToString() : "";
                        string judge = Get("judgeResult");
                        string judgeText = judge == "1" ? "合格" : judge == "2" ? "待复检" : judge == "3" ? "不合格" : "待判";
                        Color judgeColor = judge == "1" ? ColorStable : judge == "2" ? ColorDynamic : ThemeRed;
                        string print = Get("printStatus");
                        string printText = print == "2" ? "已打印" : print == "1" ? "已授权" : print == "3" ? "补打" : "未打印";
                        int row = _gridToday.Rows.Add(Get("rollCode"), Get("netWeight"), judgeText, printText, Get("weighedTime"));
                        _gridToday.Rows[row].Cells[2].Style.ForeColor = judgeColor;
                    }
                }
            });
        }
        catch (Exception ex)
        {
            // 友好文案：用户能看懂，技术细节仍入文件日志
            Log.Error("今日看板刷新失败: " + ex.Message);
        }
    }

    private async Task RunSafeAsync(Func<Task> action)
    {
        try { await action(); }
        catch (Exception ex) { Log.Error("操作异常: " + ex.Message); }
    }

    protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
    {
        switch (keyData)
        {
            case Keys.F2:
                _ = RunSafeAsync(DoSubmitWeightAsync);
                return true;
            case Keys.F5:
                _ = RunSafeAsync(DoChangeWorkOrderAsync);
                return true;
        }
        return base.ProcessCmdKey(ref msg, keyData);
    }

    // ==================== 任务流 ====================

    /// <summary>任务加载兜底：失败不静默——上屏提示并标记，恢复在线/定时器自动重试。</summary>
    private async Task LoadTaskFlowSafeAsync()
    {
        try
        {
            await LoadTaskFlowAsync();
            _taskLoadFailed = false;
        }
        catch (Exception ex)
        {
            _taskLoadFailed = true;
            Log.Error("获取称重任务失败: " + ex.Message);
            SafeInvoke(() =>
            {
                _lblOrderNo.Text = "获取称重任务失败";
                _lblOrderMeta.Text = ex.Message + "（服务端恢复在线后自动重试，也可按 F5 手动刷新）";
                _lblNominal.Text = "—";
            });
        }
    }

    private async Task LoadTaskFlowAsync()
    {
        var resp = await _api.GetTaskAsync(_config.DeviceCode);
        var candidates = resp.Candidates.Count > 0 ? resp.Candidates : (resp.Tasks.Count > 0 ? resp.Tasks : new List<AgentTaskCandidate>());
        if (resp.Current != null && candidates.All(c => c.WorkOrderId != resp.Current.WorkOrderId))
            candidates.Insert(0, resp.Current);

        AgentTaskCandidate? chosen = null;
        if (candidates.Count == 1)
        {
            chosen = resp.Current ?? candidates[0];
        }
        else if (candidates.Count > 1)
        {
            using var dlg = new CandidateSelectForm(candidates);
            if (dlg.ShowDialog(this) != DialogResult.OK) return;
            chosen = dlg.Selected;
        }
        if (chosen == null)
        {
            _lblOrderNo.Text = "无待执行派工工单";
            _lblOrderMeta.Text = "请联系调度在本机台派工";
            _lblNominal.Text = "—";
            return;
        }
        // 多工单候选：卡片上已展示规格/标称/进度并点了"选定并确认"→ 直接生效，不再二次弹框
        if (candidates.Count > 1)
        {
            await ApplyTaskAsync(chosen);
            return;
        }
        // 单工单：保留确认页防呆（强制核对规格与标称净重）
        await ConfirmTaskAsync(chosen);
    }

    /// <summary>工单确认生效：更新界面 + 预置去皮 + 写日志（候选选定后直接调用，不弹确认框）。</summary>
    private async Task ApplyTaskAsync(AgentTaskCandidate task)
    {
        _currentTask = new AgentTaskResponse { Current = task };
        SafeInvoke(() => SetOrderInfo(task));
        _lblResult.Text = "工单已确认，按 F2 称重提交";
        _lblResult.ForeColor = ColorStable;
        AppendLog($"工单已确认: {task.WorkOrderNo}（规格 {task.Spec} / 标称 {task.NominalNetWeight} kg）");

        if (task.TareWeight > 0)
        {
            try
            {
                await _scale.TareAsync(task.TareWeight);
                AppendLog($"已预置去皮 TA {task.TareWeight} kg");
            }
            catch (Exception ex) { AppendLog("预置去皮失败(可现场手动去皮): " + ex.Message); }
        }
    }

    private async Task ConfirmTaskAsync(AgentTaskCandidate task)
    {
        if (AgentDialogs.ShowTaskConfirm(this, task) != DialogResult.OK)
        {
            // 取消确认：不卡在"启动中"，明确提示如何重新进入
            SafeInvoke(() =>
            {
                _lblOrderNo.Text = "未选择工单";
                _lblOrderMeta.Text = "已取消工单确认。按 F5 重新获取，或等待服务端事件自动刷新。";
                _lblNominal.Text = "—";
            });
            _lblResult.Text = "等待确认工单";
            _lblResult.ForeColor = ThemeText;
            return;
        }

        await ApplyTaskAsync(task);
    }

    private async Task DoChangeWorkOrderAsync()
    {
        if (_currentTask?.Current != null)
        {
            var ask = AgentDialogs.Confirm(this, "更换工单",
                "改选工单将写入审计日志（质量关键动作）。\n确认更换？",
                "确认更换", "取 消");
            if (ask != DialogResult.OK) return;
        }
        await LoadTaskFlowAsync();
    }

    // ==================== 称重提交（F2） ====================

    private async Task DoSubmitWeightAsync()
    {
        if (_submitting) return;
        var task = _currentTask?.Current;
        if (task == null)
        {
            MessageBox.Show(this, "请先确认工单（启动时确认或按 F5 更换）。", "提示");
            return;
        }

        _submitting = true;
        try
        {
            _lblResult.Text = "称重中…等待稳态";
            _lblResult.ForeColor = ThemeSub;

            var reading = await _scale.GetStableWeightAsync(8000);
            if (reading == null)
            {
                SetResult("未取得稳态重量（动态重量不上传不判定），请放稳后重试", ThemeRed);
                return;
            }
            AppendLog($"稳态取重: 毛 {reading.GrossWeight:0.###} / 皮 {reading.TareWeight:0.###} / 净 {reading.NetWeight:0.###} kg");

            var record = new WeighRecord
            {
                DeviceCode = _config.DeviceCode,
                WorkOrderId = task.WorkOrderId,
                GrossWeight = reading.GrossWeight,
                TareWeight = task.TareWeight,
                ScaleNo = _config.DeviceCode,
                WeighedTime = _heartbeat.ServerTimeUtc,
                AgentSeq = _offline.NextAgentSeq()
            };

            WeighResponse resp;
            try
            {
                resp = await _api.SubmitWeighAsync(record);
            }
            catch (Exception ex)
            {
                _offline.Add(record);
                SetResult($"网络异常，已离线缓存（队列 {_offline.Count} 卷，恢复后补传）", ColorDynamic);
                Log.Error("称重提交失败已离线缓存: " + ex.Message);
                return;
            }

            ShowJudge(resp);
        }
        finally
        {
            _submitting = false;
        }
    }

    private void ShowJudge(WeighResponse r)
    {
        _pendingRollCode = r.RollCode;
        switch (r.JudgeResult)
        {
            case 1:
                SetResult($"合格 ✓  净重 {r.NetWeight:0.###} kg  卷码 {r.RollCode}", ColorStable);
                SetPrintButton(true, "打印合格证", ColorStable);
                break;
            case 2:
                SetResult($"待复检/让步  偏差 {r.Deviation:0.###}（限 {r.ValMin:0.##}~{r.ValMax:0.##}）{r.JudgeMsg}", ColorDynamic);
                SetPrintButton(true, "打印（需处置放行）", ColorDynamic);
                break;
            default:
                SetResult($"不合格（禁打）  净重 {r.NetWeight:0.###} kg  偏差 {r.Deviation:0.###}（限 {r.ValMin:0.##}~{r.ValMax:0.##}）{r.JudgeMsg}", ThemeRed);
                SetPrintButton(false, "不合格 · 禁止打印", ThemeCard);
                break;
        }
    }

    private void SetPrintButton(bool enabled, string text, Color back)
    {
        SafeInvoke(() =>
        {
            _btnPrint.Enabled = enabled;
            _btnPrint.Text = text;
            _btnPrint.BackColor = enabled ? back : Color.FromArgb(45, 52, 70);
            _btnPrint.ForeColor = enabled ? Color.White : ThemeSub;
        });
    }

    /// <summary>打印按钮：合格卷申请授权 → 打印队列（授权校验/一次性核销仍在后端）。</summary>
    private async Task DoPrintAsync()
    {
        if (string.IsNullOrEmpty(_pendingRollCode)) return;
        _btnPrint.Enabled = false;
        try
        {
            await AuthorizeAndPrintAsync(_pendingRollCode);
        }
        catch (Exception ex)
        {
            SetResult("打印被拒绝：" + ex.Message, ThemeRed);
            Log.Error("打印授权失败: " + ex.Message);
        }
        finally
        {
            _btnPrint.Enabled = true;
        }
    }

    private async Task AuthorizeAndPrintAsync(string rollCode)
    {
        _lblPrint.Text = "打印状态：申请授权中…";
        var auth = await _api.AuthorizePrintAsync(rollCode);
        AppendLog($"打印授权已签发 authNo={auth.AuthNo}（5 分钟内有效、一次性核销）");
        _printQueue.Enqueue(auth.AuthNo, rollCode, auth.Tspl);
        _lblPrint.Text = $"打印状态：发送中… {rollCode}";
    }

    private async Task OnPrintReceiptAsync(string authNo, string rollCode, string result)
    {
        SafeInvoke(() =>
        {
            _lblPrint.Text = result == "0"
                ? $"打印状态：打印成功，回执已核销  {rollCode}"
                : $"打印状态：打印失败 — {result}";
            if (result == "0")
            {
                _btnPrint.Text = "本卷完成 ✓";
                _btnPrint.Enabled = false;
                _pendingRollCode = null;
                // 引导下一卷：不用退出，放下一卷上秤按 F2 即可
                SafeInvoke(() =>
                {
                    _lblResult.Text = "本卷完成 ✓　放下一卷上秤，按 F2 称重下一卷";
                    _lblResult.ForeColor = ThemeText;
                });
            }
        });

        try
        {
            await _api.PrintReceiptAsync(authNo, rollCode, result);
            AppendLog($"打印回执已提交: {rollCode} result={result}");
        }
        catch (Exception ex)
        {
            Log.Error($"打印回执提交失败({rollCode})，如授权过期请走补打流程: " + ex.Message);
        }
    }

    private void SetResult(string text, Color color)
    {
        SafeInvoke(() =>
        {
            _lblResult.Text = text;
            _lblResult.ForeColor = color;
        });
    }

    private sealed class TaskConfirmForm : Form
    {
        public TaskConfirmForm(AgentTaskCandidate t)
        {
            Text = "确认称重工单";
            FormBorderStyle = FormBorderStyle.FixedDialog;
            StartPosition = FormStartPosition.CenterParent;
            MaximizeBox = false;
            MinimizeBox = false;
            ShowInTaskbar = false;
            Font = new Font("微软雅黑", 12F);
            BackColor = ThemeCard;
            ForeColor = ThemeText;

            var lbl = new Label
            {
                Text = $"工单号:  {t.WorkOrderNo}\n\n" +
                       $"规　格:  {t.Spec}\n\n" +
                       $"标称净重:  {t.NominalNetWeight} kg\n\n" +
                       $"公差:  {t.ValMin:0.##} ~ {t.ValMax:0.##} kg    皮重: {t.TareWeight} kg",
                Bounds = new Rectangle(24, 16, 440, 220),
                TextAlign = ContentAlignment.MiddleLeft
            };
            var ok = new Button
            {
                Text = "确认，开始称重", DialogResult = DialogResult.OK,
                Bounds = new Rectangle(110, 250, 170, 46)
            };
            var cancel = new Button { Text = "取消", DialogResult = DialogResult.Cancel, Bounds = new Rectangle(300, 250, 120, 46) };
            AcceptButton = ok;
            CancelButton = cancel;
            Controls.AddRange(new Control[] { lbl, ok, cancel });
            ClientSize = new Size(490, 320);
        }
    }
    private sealed class CandidateSelectForm : Form
    {
        public AgentTaskCandidate? Selected { get; private set; }

        public CandidateSelectForm(List<AgentTaskCandidate> candidates)
        {
            Text = "更换工单（仅本机台已派工工单）";
            FormBorderStyle = FormBorderStyle.FixedDialog;
            StartPosition = FormStartPosition.CenterParent;
            MaximizeBox = false;
            MinimizeBox = false;
            ShowInTaskbar = false;
            Font = new Font("微软雅黑", 11F);

            var list = new ListBox { Bounds = new Rectangle(16, 12, 500, 240) };
            foreach (var c in candidates)
                list.Items.Add($"{c.WorkOrderNo}    {c.Spec}    标称 {c.NominalNetWeight} kg    公差 {c.ValMin:0.##}~{c.ValMax:0.##}");

            var ok = new Button
            {
                Text = "选定并确认", DialogResult = DialogResult.OK, Enabled = false,
                Bounds = new Rectangle(230, 270, 150, 42)
            };
            list.SelectedIndexChanged += (_, _) => ok.Enabled = list.SelectedIndex >= 0;
            ok.Click += (_, _) => Selected = candidates[list.SelectedIndex];
            var cancel = new Button { Text = "取消", DialogResult = DialogResult.Cancel, Bounds = new Rectangle(400, 270, 110, 42) };

            Controls.AddRange(new Control[] { list, ok, cancel });
            AcceptButton = ok;
            CancelButton = cancel;
            ClientSize = new Size(532, 330);
        }
    }

    /// <summary>运行日志独立窗口：仅显示，主界面关闭后仍可查看历史。</summary>
    internal sealed class LogWindow : Form
    {
        private readonly ListBox _list = new();
        private readonly Action _onF2;
        private readonly Action _onF5;

        public LogWindow(Action onF2, Action onF5)
        {
            _onF2 = onF2;
            _onF5 = onF5;
            Text = "AgentCb 运行日志";
            FormBorderStyle = FormBorderStyle.Sizable;
            StartPosition = FormStartPosition.CenterScreen;
            Font = new Font("Consolas", 9.5F);
            BackColor = Color.FromArgb(16, 24, 43);
            ForeColor = Color.FromArgb(200, 211, 232);
            ClientSize = new Size(720, 480);
            _list.Dock = DockStyle.Fill;
            _list.BorderStyle = BorderStyle.None;
            _list.HorizontalScrollbar = false;
            Controls.Add(_list);
            LoadTodayHistory();
        }

        /// <summary>打开时加载当天日志文件的历史（服务器连接/对时/称重等启动信息不丢失）。</summary>
        private void LoadTodayHistory()
        {
            try
            {
                var file = Path.Combine(AppContext.BaseDirectory, "logs",
                    "agent-" + DateTime.Now.ToString("yyyyMMdd") + ".log");
                if (!File.Exists(file)) return;
                var lines = File.ReadAllLines(file);
                // 倒序插入（最新在最上），最多 500 条
                for (int i = lines.Length - 1; i >= 0 && _list.Items.Count < 500; i--)
                {
                    if (!string.IsNullOrWhiteSpace(lines[i])) _list.Items.Add(lines[i]);
                }
            }
            catch (Exception ex)
            {
                _list.Items.Add("历史日志加载失败: " + ex.Message);
            }
        }

        public void AppendLog(string msg)
        {
            if (_list.Items.Count > 500) _list.Items.Clear();
            _list.Items.Insert(0, msg);
        }

        /// <summary>日志窗口聚焦时 F2/F5 转发主界面执行（不吞热键）。</summary>
        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (keyData == Keys.F2) { _onF2(); return true; }
            if (keyData == Keys.F5) { _onF5(); return true; }
            return base.ProcessCmdKey(ref msg, keyData);
        }
    }
}