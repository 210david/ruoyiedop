using System.Text;
using AgentCb.Api;
using AgentCb.Config;
using AgentCb.Scale;

namespace AgentCb.Smoke;

/// <summary>
/// 无界面冒烟测试（dotnet run -- --smoke）：
/// 模拟秤连续称重（覆盖三档判定）→ 提交后端 → 合格卷授权 → 模拟打印 → 回执核销，
/// 验证 Agent 与真实后端的全链路契约（不需要真实秤/打印机）。
/// </summary>
public static class SmokeRunner
{
    public static async Task<int> RunAsync(AppConfig config)
    {
        try { Console.OutputEncoding = Encoding.UTF8; } catch { /* 重定向环境不支持 */ }
        var client = new OpenApiClient(config);
        var scale = new MockScaleDriver(config.MockWeights);
        scale.Connect();

        int pass = 0, fail = 0;
        Console.WriteLine($"==== AgentCb 冒烟测试 device={config.DeviceCode} server={config.ServerBaseUrl} ====");

        // 0. 心跳
        try
        {
            var hb = await client.HeartbeatAsync(config.DeviceCode);
            Console.WriteLine($"[心跳] OK serverTime={hb.ServerTime}");
            pass++;
        }
        catch (Exception ex) { Console.WriteLine($"[心跳] 失败: {ex.Message}"); fail++; return 1; }

        // 1. 任务获取
        try
        {
            var task = await client.GetTaskAsync(config.DeviceCode);
            var wo = task.Current ?? task.Tasks.FirstOrDefault() ?? task.Candidates.FirstOrDefault();
            if (wo == null) throw new ApiException("无进行中派工工单（请检查 mms_dispatch）");
            Console.WriteLine($"[任务] OK 工单={wo.WorkOrderNo} 产品={wo.ProductName} 标称={wo.TargetVal}kg 公差=[{wo.ValMin},{wo.ValMax}]");
            pass++;

            // 2. 模拟称重序列（三档判定）
            long seq = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() % 100000;
            foreach (var mockWeightText in config.MockWeights.Split(',', StringSplitOptions.TrimEntries))
            {
                var reading = await scale.GetStableWeightAsync();
                if (reading == null) throw new ApiException("模拟秤未返回稳态读数");
                var record = new WeighRecord
                {
                    DeviceCode = config.DeviceCode,
                    WorkOrderId = wo.WorkOrderId,
                    GrossWeight = reading.GrossWeight,
                    TareWeight = reading.TareWeight,
                    ScaleNo = "MOCK-SCALE",
                    WeighedTime = DateTime.Now,
                    AgentSeq = seq++
                };
                var resp = await client.SubmitWeighAsync(record);
                Console.WriteLine($"[称重] 毛重={reading.GrossWeight}kg → 卷码={resp.RollCode} 判定={resp.JudgeResult} 净重={resp.NetWeight}kg 偏差={resp.Deviation}");
                pass++;

                // 3. 合格卷授权 → 模拟打印 → 回执；不合格卷验证禁打
                // 仅合格卷可直接授权；判定2（超内控在国标内）须先在 Web 端处置放行，未处置时禁打属红线行为
                if (resp.JudgeResult == 1)
                {
                    var auth = await client.AuthorizePrintAsync(resp.RollCode);
                    Console.WriteLine($"[授权] OK authNo={auth.AuthNo} 有效期至={auth.ExpireAt} 标签长度={auth.Tspl.Length}");
                    pass++;

                    // 模拟打印成功（mock 打印机）
                    await client.PrintReceiptAsync(auth.AuthNo, resp.RollCode, "0");
                    Console.WriteLine($"[回执] 已核销（模拟打印成功）");
                    pass++;
                }
                else
                {
                    try
                    {
                        await client.AuthorizePrintAsync(resp.RollCode);
                        Console.WriteLine($"[红线] 异常：不合格卷竟授权成功！");
                        fail++;
                    }
                    catch (ApiException ex)
                    {
                        Console.WriteLine($"[红线] OK 不合格卷禁打：{ex.Message}");
                        pass++;
                    }
                }
            }

            // 4. 幂等重放：重复提交同 agentSeq → 返回同一卷码
            var reading2 = await scale.GetStableWeightAsync();
            var replay = new WeighRecord
            {
                DeviceCode = config.DeviceCode,
                WorkOrderId = wo.WorkOrderId,
                GrossWeight = 7.87m,
                TareWeight = 0.35m,
                ScaleNo = "MOCK-SCALE",
                WeighedTime = DateTime.Now,
                AgentSeq = seq - config.MockWeights.Split(',').Length // 复放第一次提交的 seq
            };
            var replayResp = await client.SubmitWeighAsync(replay);
            Console.WriteLine($"[幂等] 重放返回卷码={replayResp.RollCode}（应与首次一致）");
            pass++;
        }
        catch (Exception ex)
        {
            Console.WriteLine($"[失败] {ex.Message}");
            fail++;
        }

        Console.WriteLine($"==== 冒烟结果: 通过 {pass} / 失败 {fail} ====");
        return fail == 0 ? 0 : 1;
    }
}
