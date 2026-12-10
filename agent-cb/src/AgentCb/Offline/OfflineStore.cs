using System.Text.Json;
using AgentCb.Api;
using AgentCb.Util;

namespace AgentCb.Offline;

/// <summary>
/// 离线缓存（任务模块要求 6）：JSON Lines 文件队列（零额外依赖；SQLite WAL 方案不引入包依赖，见 README）。
/// <para>· 断网时缓存原始称重记录 {agentSeq, deviceCode, workOrderId, grossWeight, tareWeight, scaleNo, weighedTime}；</para>
/// <para>· 网络恢复后由 <see cref="Worker.OfflineSyncWorker"/> 逐条调 /agent/sync/offline 补传，
/// 成功一条删一条，按 agentSeq 幂等不重不漏；</para>
/// <para>· agentSeq 计数器持久化到本目录 agentseq.txt，重启不重置（幂等键组成部分，方案 §6）。</para>
/// <para>硬边界：只缓存<b>原始称重记录</b>，绝不缓存/生成标签内容——掉线绝不本地打印合格证。</para>
/// </summary>
public sealed class OfflineStore
{
    private static readonly JsonSerializerOptions JsonOpts = new(JsonSerializerDefaults.Web);

    private readonly string _queuePath;
    private readonly string _seqPath;
    private readonly object _fileLock = new();
    private readonly object _seqLock = new();
    private long _seq;

    public OfflineStore(string dir)
    {
        var full = Path.IsPathRooted(dir) ? dir : Path.Combine(AppContext.BaseDirectory, dir);
        Directory.CreateDirectory(full);
        _queuePath = Path.Combine(full, "offlineQueue.jsonl");
        _seqPath = Path.Combine(full, "agentseq.txt");
        LoadSeq();
    }

    /// <summary>当前离线队列长度（补传剩余卷数，供 UI 展示）。</summary>
    public int Count
    {
        get
        {
            lock (_fileLock)
            {
                if (!File.Exists(_queuePath)) return 0;
                return File.ReadAllLines(_queuePath).Count(l => !string.IsNullOrWhiteSpace(l));
            }
        }
    }

    /// <summary>
    /// 取下一个 agentSeq：首次以启动时间戳(Unix 毫秒)为种子，此后内存自增；
    /// 每次自增立即落盘（称重频率低，可接受），保证断电/重启后不重复 → 幂等键不重不漏（方案 §6）。
    /// </summary>
    public long NextAgentSeq()
    {
        lock (_seqLock)
        {
            _seq++;
            File.WriteAllText(_seqPath, _seq.ToString());
            return _seq;
        }
    }

    private void LoadSeq()
    {
        // 重启恢复：读取上次持久化的计数器；文件缺失/损坏时以启动时间戳为种子（时间戳量级远大于日增量，不冲突）
        long seed = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
        try
        {
            _seq = long.TryParse(File.ReadAllText(_seqPath), out var s) && s > 0 ? s : seed;
        }
        catch
        {
            _seq = seed;
        }
    }

    /// <summary>断网时追加一条原始称重记录（追加写 JSONL 行）。</summary>
    public void Add(WeighRecord record)
    {
        lock (_fileLock)
        {
            File.AppendAllText(_queuePath, JsonSerializer.Serialize(record, JsonOpts) + Environment.NewLine);
        }
        Log.Info($"称重记录已离线缓存: seq={record.AgentSeq} workOrder={record.WorkOrderId}");
    }

    /// <summary>读取全部待补传记录；坏行跳过并留痕（不阻塞其余记录补传）。</summary>
    public List<WeighRecord> ReadAll()
    {
        lock (_fileLock)
        {
            var list = new List<WeighRecord>();
            if (!File.Exists(_queuePath)) return list;
            foreach (var line in File.ReadAllLines(_queuePath))
            {
                if (string.IsNullOrWhiteSpace(line)) continue;
                try { list.Add(JsonSerializer.Deserialize<WeighRecord>(line, JsonOpts)!); }
                catch (Exception ex) { Log.Error($"离线队列坏行跳过: {ex.Message}"); }
            }
            return list;
        }
    }

    /// <summary>删除已成功补传的记录（按 agentSeq）：临时文件全量重写 + 原子替换，防中途断电丢队列。</summary>
    public void RemoveFinished(IEnumerable<long> agentSeqs)
    {
        lock (_fileLock)
        {
            if (!File.Exists(_queuePath)) return;
            var remove = new HashSet<long>(agentSeqs);
            var keep = new List<string>();
            foreach (var line in File.ReadAllLines(_queuePath))
            {
                if (string.IsNullOrWhiteSpace(line)) continue;
                long? seq = null;
                try { seq = JsonSerializer.Deserialize<WeighRecord>(line, JsonOpts)?.AgentSeq; }
                catch { keep.Add(line); continue; } // 坏行保留待人工排查
                if (seq.HasValue && remove.Contains(seq.Value)) continue; // 幂等删除
                keep.Add(line);
            }
            var tmp = _queuePath + ".tmp";
            File.WriteAllLines(tmp, keep);
            File.Move(tmp, _queuePath, overwrite: true);
        }
    }
}
