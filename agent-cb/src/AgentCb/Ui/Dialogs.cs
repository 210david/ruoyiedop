using AgentCb.Api;

namespace AgentCb.Ui;

/// <summary>
/// 深色主题弹窗组件（与工位屏同一视觉体系）：工单确认页 / 候选选择 / 通用确认框。
/// </summary>
internal static class AgentDialogs
{
    public static readonly Color Card = Color.FromArgb(26, 36, 64);
    public static readonly Color Bg = Color.FromArgb(16, 24, 43);
    public static readonly Color Text = Color.FromArgb(200, 211, 232);
    public static readonly Color Sub = Color.FromArgb(127, 141, 176);
    public static readonly Color Blue = Color.FromArgb(64, 158, 255);
    public static readonly Color Green = Color.FromArgb(103, 194, 58);
    public static readonly Color Orange = Color.FromArgb(230, 162, 60);
    public static readonly Color Red = Color.FromArgb(245, 108, 108);

    private static Button BigButton(string text, Color back, int x, int y, int w) => new()
    {
        Text = text, DialogResult = DialogResult.OK,
        Bounds = new Rectangle(x, y, w, 46),
        FlatStyle = FlatStyle.Flat, FlatAppearance = { BorderSize = 0 },
        BackColor = back, ForeColor = Color.White,
        Font = new Font("微软雅黑", 11F, FontStyle.Bold),
        Cursor = Cursors.Hand
    };

    private static Label Title(string text, int top) => new()
    {
        Text = text, ForeColor = Color.White,
        Font = new Font("微软雅黑", 13F, FontStyle.Bold),
        Bounds = new Rectangle(28, top, 460, 30)
    };

    private static Label Info(string text, int top, int height, Color? color = null) => new()
    {
        Text = text,
        ForeColor = color ?? Text,
        Font = new Font("微软雅黑", 10.5F),
        Bounds = new Rectangle(28, top, 460, height)
    };

    private static Label Accent(int top) => new()
    {
        Bounds = new Rectangle(16, top, 5, 34), BackColor = Blue
    };

    private static Button BigCancelButton(string text, int x, int y, int w) => new()
    {
        Text = text, DialogResult = DialogResult.Cancel,
        Bounds = new Rectangle(x, y, w, 46),
        FlatStyle = FlatStyle.Flat, FlatAppearance = { BorderSize = 0 },
        BackColor = Color.FromArgb(45, 52, 70), ForeColor = Color.White,
        Font = new Font("微软雅黑", 11F),
        Cursor = Cursors.Hand
    };

    /// <summary>通用确认框（替换系统 MessageBox 警告弹窗）：深色 + 警示橙条。</summary>
    public static DialogResult Confirm(IWin32Window owner, string title, string message, string okText, string cancelText)
    {
        using var dlg = new Form
        {
            Text = title,
            FormBorderStyle = FormBorderStyle.FixedDialog,
            StartPosition = FormStartPosition.CenterParent,
            MaximizeBox = false, MinimizeBox = false, ShowInTaskbar = false,
            Font = new Font("微软雅黑", 11F),
            BackColor = Bg, ForeColor = Text,
            ClientSize = new Size(520, 240)
        };
        var accent = new Panel { Bounds = new Rectangle(16, 26, 5, 56), BackColor = Orange };
        var icon = new Label
        {
            Text = "⚠", ForeColor = Orange,
            Font = new Font("Segoe UI", 20F, FontStyle.Bold),
            Bounds = new Rectangle(34, 26, 44, 56),
            TextAlign = ContentAlignment.MiddleCenter
        };
        var msg = new Label
        {
            Text = message,
            ForeColor = Text,
            Font = new Font("微软雅黑", 11F),
            Bounds = new Rectangle(92, 26, 400, 90)
        };
        var ok = BigButton(okText, Orange, 210, 170, 140);
        ok.DialogResult = DialogResult.OK;
        var cancel = BigCancelButton(cancelText, 364, 170, 140);
        dlg.Controls.AddRange(new Control[] { accent, icon, msg, ok, cancel });
        dlg.AcceptButton = ok;
        dlg.CancelButton = cancel;
        return dlg.ShowDialog(owner);
    }

    /// <summary>工单确认页（防呆：强制展示 规格 + 标称净重 + 卷进度，确认后才允许 F2 称重）。</summary>
    public static DialogResult ShowTaskConfirm(IWin32Window owner, AgentTaskCandidate t)
    {
        using var dlg = new Form
        {
            Text = "确认称重工单",
            FormBorderStyle = FormBorderStyle.FixedDialog,
            StartPosition = FormStartPosition.CenterParent,
            MaximizeBox = false, MinimizeBox = false, ShowInTaskbar = false,
            Font = new Font("微软雅黑", 10.5F),
            BackColor = Bg, ForeColor = Text,
            ClientSize = new Size(520, 400)
        };
        var header = new Panel { Bounds = new Rectangle(16, 18, 488, 92), BackColor = Card };
        var wo = new Label
        {
            Text = t.WorkOrderNo, ForeColor = Color.White,
            Font = new Font("微软雅黑", 16F, FontStyle.Bold),
            Bounds = new Rectangle(18, 10, 300, 34)
        };
        var nominal = new Label
        {
            Text = (t.NominalNetWeight > 0 ? t.NominalNetWeight : (t.TargetVal ?? 0)).ToString("0.##") + " kg",
            ForeColor = Blue,
            Font = new Font("微软雅黑", 18F, FontStyle.Bold),
            Bounds = new Rectangle(320, 10, 150, 38),
            TextAlign = ContentAlignment.MiddleRight
        };
        var nominalSub = new Label
        {
            Text = "标称净重", ForeColor = Sub,
            Font = new Font("微软雅黑", 8.5F),
            Bounds = new Rectangle(320, 52, 150, 20),
            TextAlign = ContentAlignment.MiddleRight
        };
        header.Controls.AddRange(new Control[] { wo, nominal, nominalSub });

        string spec = string.IsNullOrWhiteSpace(t.Spec) ? (string.IsNullOrWhiteSpace(t.SpecModel) ? "-" : t.SpecModel) : t.Spec;
        var body = new Label
        {
            Text = $"物料：{t.MaterialName}\n" +
                   $"规格：{spec}\n" +
                   $"公差：{t.ValMin:0.##} ~ {t.ValMax:0.##} kg　　皮重(自动预置)：{t.TareWeight:0.###} kg\n" +
                   $"进度：已称 {t.RolledQty} / 计划 {(t.PlanQty.HasValue && t.PlanQty > 0 ? t.PlanQty.Value.ToString("0") : "-")} 卷",
            ForeColor = Text,
            Font = new Font("微软雅黑", 11F),
            Bounds = new Rectangle(28, 122, 460, 120)
        };
        var warn = new Label
        {
            Text = "请核对规格与标称净重与实物一致后确认（防呆）",
            ForeColor = Sub,
            Font = new Font("微软雅黑", 9F),
            Bounds = new Rectangle(28, 246, 460, 22)
        };
        var ok = BigButton("确认，开始称重", Green, 96, 286, 190);
        var cancel = BigCancelButton("取 消", 306, 286, 130);
        dlg.Controls.AddRange(new Control[] { header, body, warn, ok, cancel });
        dlg.AcceptButton = ok;
        dlg.CancelButton = cancel;
        return dlg.ShowDialog(owner);
    }

    /// <summary>多工单候选选择（候选只限本机台已派工工单）：卡片式深色列表，选中高亮。</summary>
    public static AgentTaskCandidate? ShowCandidateSelect(IWin32Window owner, List<AgentTaskCandidate> candidates)
    {
        AgentTaskCandidate? selected = null;
        using var dlg = new Form
        {
            Text = "更换工单（仅本机台已派工工单）",
            FormBorderStyle = FormBorderStyle.FixedDialog,
            StartPosition = FormStartPosition.CenterParent,
            MaximizeBox = false, MinimizeBox = false, ShowInTaskbar = false,
            Font = new Font("微软雅黑", 10.5F),
            BackColor = Bg, ForeColor = Text,
            ClientSize = new Size(560, 120 + candidates.Count * 92 + 70)
        };
        var title = new Label
        {
            Text = "请选择要称重的工单",
            ForeColor = Color.White,
            Font = new Font("微软雅黑", 13F, FontStyle.Bold),
            Bounds = new Rectangle(24, 16, 400, 32)
        };
        dlg.Controls.Add(title);

        var cards = new List<Panel>();
        int top = 58;
        foreach (var c in candidates)
        {
            string spec = string.IsNullOrWhiteSpace(c.Spec) ? (string.IsNullOrWhiteSpace(c.SpecModel) ? "-" : c.SpecModel) : c.Spec;
            var card = new Panel
            {
                Bounds = new Rectangle(24, top, 512, 80),
                BackColor = Card,
                Tag = c,
                Cursor = Cursors.Hand
            };
            var wo = new Label
            {
                Text = c.WorkOrderNo, ForeColor = Color.White,
                Font = new Font("微软雅黑", 12F, FontStyle.Bold),
                Bounds = new Rectangle(14, 8, 240, 26)
            };
            var mat = new Label
            {
                Text = $"{c.MaterialName}    {spec}",
                ForeColor = Sub,
                Font = new Font("微软雅黑", 9F),
                Bounds = new Rectangle(14, 40, 300, 22)
            };
            var right = new Label
            {
                Text = $"标称 {(c.NominalNetWeight > 0 ? c.NominalNetWeight : (c.TargetVal ?? 0)).ToString("0.##")} kg\n公差 {c.ValMin:0.##}~{c.ValMax:0.##}    已称 {c.RolledQty} 卷",
                ForeColor = Text,
                Font = new Font("微软雅黑", 9F),
                Bounds = new Rectangle(310, 8, 190, 64)
            };
            card.Controls.AddRange(new Control[] { wo, mat, right });
            card.Click += (_, _) =>
            {
                selected = (AgentTaskCandidate)card.Tag;
                foreach (var p in cards) p.BackColor = Card;
                card.BackColor = Color.FromArgb(40, 60, 100);
            };
            card.DoubleClick += (_, _) => { selected = (AgentTaskCandidate)card.Tag; dlg.DialogResult = DialogResult.OK; dlg.Close(); };
            cards.Add(card);
            dlg.Controls.Add(card);
            top += 92;
        }

        var ok = BigButton("选定并确认", Green, 200, top + 12, 170);
        ok.Enabled = false;
        ok.Click += (_, _) => { if (selected == null) ok.Enabled = false; };
        var cancel = BigCancelButton("取 消", 390, top + 12, 140);
        dlg.Controls.Add(ok);
        dlg.Controls.Add(cancel);
        // 选中后启用确定
        foreach (var card in cards)
            card.Click += (_, _) => ok.Enabled = true;

        if (dlg.ShowDialog(owner) == DialogResult.OK) return selected;
        return null;
    }
}
