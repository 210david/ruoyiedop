using System.Text.RegularExpressions;

namespace AgentCb.Labeling;

/// <summary>
/// 标签模板 ${field} 变量替换（任务模块要求 4，与后端 renderLabel 同名变量）。
/// <para><b>注意（方案 §6.1）</b>：后端 authorize 返回的 tspl/zpl 文本即最终打印内容，
/// Agent 打印时<b>原样发送，不再二次渲染</b>；本渲染器仅保留用于本地占位/预览展示
/// （如把工单信息填入 §8 模板示例在屏上预览，便于现场核对变量名）。</para>
/// </summary>
public static class LabelRenderer
{
    // ${field}，字段名限字母数字下划线；模板示例见方案 §8
    private static readonly Regex FieldPattern = new(@"\$\{(\w+)\}",
        RegexOptions.Compiled, TimeSpan.FromSeconds(1));

    /// <summary>替换全部变量；fields 未覆盖的占位符保持原样（便于现场发现模板与字段不匹配）。</summary>
    public static string Render(string template, IReadOnlyDictionary<string, string> fields)
    {
        return FieldPattern.Replace(template, m =>
        {
            var key = m.Groups[1].Value;
            return fields.TryGetValue(key, out var v) ? v : m.Value;
        });
    }

    /// <summary>列出模板中的全部占位符（本地预览时提示缺失字段用）。</summary>
    public static IReadOnlyList<string> ExtractFields(string template)
    {
        var list = new List<string>();
        foreach (Match m in FieldPattern.Matches(template))
            if (!list.Contains(m.Groups[1].Value)) list.Add(m.Groups[1].Value);
        return list;
    }
}
