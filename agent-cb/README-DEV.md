# AgentCb — 中博塑料称重打标 本地工位 Agent（开发说明）

> 对应方案：《中博塑料称重打标自动判定开发方案-2026-12-08》§2 / §3 / §6.1 / §9 / §11
> 版本：0.1.0（源码交付稿）

## ⚠️ 未编译验证

**本机无 dotnet SDK，全部代码未经过编译验证。** PoC 前必须先 `dotnet build` 通过，
并按"自检与已知风险"一节逐条核对。代码为可读、结构完整、注释充分的源码交付稿，
字段命名、JSON 包裹格式等以与后端 `OpenMesController` 联调为准。

## 项目结构

```
agent-cb/
├── AgentCb.sln                          # 手写 sln
├── scripts/
│   ├── install.bat                      # 放快捷方式到 shell:startup 开机自启
│   ├── start.bat / stop.bat / status.bat# pause 防闪退；status 用 netstat 判连接不依赖 curl
└── src/AgentCb/
    ├── AgentCb.csproj                   # net8.0-windows, UseWindowsForms, System.IO.Ports 8.0.0
    ├── Program.cs                       # 入口：单实例互斥体、全局异常兜底、配置加载
    ├── appsettings.template.json        # 配置模板（复制为 appsettings.json）
    ├── Config/AppConfig.cs              # 模块1 配置
    ├── Scale/IScaleDriver.cs            # 模块2 秤驱动接口
    ├── Scale/SicsScaleDriver.cs         #       IND231/236 驱动（SICS + 连续输出帧解析）
    ├── Api/OpenApiModels.cs             # 模块3 OpenAPI 模型
    ├── Api/OpenApiClient.cs             #       X-API-Key 客户端（6 个接口）
    ├── Label/LabelRenderer.cs           # 模块4 ${field} 渲染器（仅本地占位展示用）
    ├── Print/PrintQueue.cs              # 模块5 TCP9100 打印 + 重试 + 回执回调
    ├── Offline/OfflineStore.cs          # 模块6 JSONL 离线队列 + agentSeq 持久化
    ├── Worker/HeartbeatWorker.cs        # 模块8 心跳 / 服务器时间
    ├── Worker/OfflineSyncWorker.cs      # 模块6 离线补传
    ├── Watchdog.cs                      # 模块9 UI 假死自重启
    ├── Ui/MainForm.cs                   # 模块7 工位屏窗口 + 托盘 + 热键 F2/F5
    └── Util/Log.cs                      # 文件日志（logs\agent-YYYYMMDD.log）
```

## 配置说明（appsettings.template.json → appsettings.json）

| 字段 | 默认 | 说明 |
|---|---|---|
| `ServerBaseUrl` | —（必填） | 后端地址，如 `http://192.168.1.10:8080` |
| `ApiKey` | —（必填） | OpenApiApp 下发的工位 Key，一工位一 Key，随 `X-API-Key` 头 |
| `DeviceCode` | —（必填） | 工位设备码；后端经 `mms_device.resource_id` 定位本机台派工单 |
| `ScalePort` | COM1 | 秤串口（IND231/236 COM1 RS-232） |
| `ScaleBaud` | 9600 | 波特率（8N1） |
| `ScaleProtocol` | sics_mt | `sics_mt`（SICS 命令主路径）或 `continuous`（纯连续输出） |
| `PrinterIp` | —（必填） | iT4X 打印机 IP（需带网口，方案 §13.1 确认项 5） |
| `PrinterPort` | 9100 | RAW 端口 |
| `PrinterLang` | zpl2 | 统一 ZPL II（方案 §8 模板语言红线；tspl 仅预留） |
| `HeartbeatIntervalSec` | 30 | 心跳间隔；开机首跳取 serverTime 对时 |
| `OfflineQueueDir` | queue | 离线缓存目录（相对 exe 或绝对路径） |

## 与后端 OpenAPI 契约对照（方案 §6.1，共 6 个接口）

| # | 方法/路径 | Agent 请求 | Agent 期望响应（envelope `{code,msg,data}`） | 幂等键 |
|---|---|---|---|---|
| 1 | `GET /openapi/v1/mes/agent/task?deviceCode=` | query: deviceCode | `data: {current?, candidates[]}`，候选含 `workOrderId/workOrderNo/materialName/spec/nominalNetWeight/valMin/valMax/tareWeight/labelTemplateVersion`；单工单返回待确认态，多工单返回候选列表（只限本机台已派工工单） | — |
| 2 | `POST /openapi/v1/mes/agent/weigh` | `{deviceCode, workOrderId, grossWeight, tareWeight, scaleNo, weighedTime, agentSeq}` | `data: {rollCode, judgeResult(1合格/2待复检/3不合格), judgeMsg, netWeight, deviation, valMin, valMax}` | `workOrderId+deviceCode+agentSeq` |
| 3 | `POST /openapi/v1/mes/agent/print/authorize` | `{rollCode}` | `data: {authNo, expireAt, tspl}`（tspl/zpl 即最终打印内容，Agent 原样发送） | `rollCode` |
| 4 | `POST /openapi/v1/mes/agent/print/receipt` | `{authNo, rollCode, result}`，result="0"成功/其他为失败原因 | 成功即核销（一次性） | `authNo` |
| 5 | `POST /openapi/v1/mes/agent/sync/offline` | `[{…weigh 记录}]` 数组 | 成功即可；Agent 按 agentSeq 逐条删除本地队列 | 同 weigh |
| 6 | `GET /openapi/v1/mes/agent/heartbeat?deviceCode=` | query: deviceCode | `data: {serverTime, pendingCount, configVersion}` | — |

**联调需对齐的字段口径（代码已按上表实现，如后端不一致只需改 `OpenApiModels.cs`）：**
- 包裹格式：代码按 RuoYi `AjaxResult` 风格解析 `{code:200, msg, data}`；`code` 缺省视为成功，非 200 报业务失败；
- JSON 命名：序列化 camelCase、反序列化大小写不敏感（`JsonSerializerDefaults.Web`）；
- `weighedTime`/`expireAt`/`serverTime` 的时区与格式（代码按 ISO8601 UTC 解析 serverTime）；
- 判定三档取值含义（1 内控合格 / 2 国标内超内控→待复检/让步 / 3 不合格禁打，方案 §7）。

## 构建步骤

```bat
:: 1) 还原 + 编译（PoC 前置门禁）
dotnet build AgentCb.sln

:: 2) 发布自包含单目录（现场工位机无需装 .NET）
dotnet publish src\AgentCb\AgentCb.csproj -c Release -r win-x64 --self-contained

:: 3) 产物在 src\AgentCb\bin\Release\net8.0-windows\win-x64\publish\，
::    拷贝到工位机安装目录（脚本默认 %脚本目录%\publish\），复制 appsettings.template.json
::    为 appsettings.json 并填写现场参数

:: 4) 运维：scripts\install.bat（开机自启）/ start.bat / stop.bat / status.bat
```

- **离线 NuGet**：包依赖仅 `System.IO.Ports 8.0.0`（WinForms 随 Windows Desktop SDK 内置）。
  若工位机/构建机无法联网，请在有网机器 `dotnet restore` 后把
  `%USERPROFILE%\.nuget\packages` 整体拷贝到离线机，或自建 NuGet 源。
- WindowsForms 不需要额外 NuGet 包；`Microsoft.NET.Sdk` 8.0.100+ SDK 自带 Windows Desktop 引用包。

## 硬边界（方案 §9，与代码注释一致）

1. Agent 不连业务库、不做判定逻辑、不存标准值；判定/授权全部来自后端。
2. 掉线时只缓存原始称重记录，绝不本地打印合格证（打印内容只能来自后端 authorize）。
3. 时间以服务器时间为准：开机先 heartbeat 拿 `serverTime`，再向仪表 `DAT/TIM` 对时；称重时刻一律用服务器时间。

## PoC 联调清单（对照方案 §11）

1. 稳态取重与人工读数一致（含小数位还原、TA 预置去皮正确）——需实测连续帧校验和覆盖范围与状态位（手册 30095474 第 6 章）；
2. 中文 + QR + Code128 同一张标签打印成功，PDA/扫码枪首扫 ≥98%（模板语言红线 ZPL II）；
3. 合格自动打印；人为制造不合格（超差砝码）后端拒绝授权、Agent 禁打；
4. 重放授权号 / 改 Agent 配置均无法出证（authNo 5 分钟一次性核销）；
5. 重复提交被拦截；断网称重 10 卷，恢复后补传不重不漏（agentSeq 幂等，验证重启后 seq 不重置）；
6. `confirmFinishReceipt` 对未完成卷拦截成功（后端侧）。

## 自检与已知风险（未编译验证，PoC 前逐条核对）

1. **未编译**：全部代码未经 `dotnet build`；可能的编译问题集中在 WinForms 事件签名、
   `record with` 表达式、`CancellationToken` 传递等，编译器会直接指出。
2. 连续帧**校验和覆盖范围按"状态A 起至 CR 异或"实现**，与手册 30095474 的精确定义可能有出入
   （也可能存在 18 字节含 ETX 的变体），PoC 必测；解析状态机对 17/18 字节帧兼容。
3. SICS 响应解析按 `S S/D/I` 三个前缀实现，未覆盖 `SIR`/`PRN` 等扩展；`S` 超时 3s 与手册一致。
4. 打印机离线时任务保留队列 60s 轮询重试；authNo 5 分钟过期会导致 `receipt` 核销被拒，
   由后端补打流程（重新签发授权）兜底，Agent 不自行重新申请授权。
5. 进程内看门狗只能检测 UI 假死（定时器停摆），**不能**捕获进程崩溃/被杀；
   整机看护建议配合 shell:startup 自启 + Windows 计划任务失败重启。
6. 离线队列选型为 **JSONL**（任务推荐，零额外依赖；SQLite WAL 方案如需可换
   `Microsoft.Data.Sqlite`，接口不变）。
7. `status.bat` 中 `SERVER_PORT` 需按现场 `ServerBaseUrl` 手工修改（bat 解析 JSON 不现实）。
8. 心跳/工单/判定字段名以联调为准，见上方契约表"联调需对齐的字段口径"。


### 模拟模式（无硬件环境联调）
- `ScaleProtocol: "mock"`：模拟秤，`MockWeights` 循环取毛重序列（默认 7.52/8.25/7.65 覆盖三档判定）
- `MockPrint: true`：模拟打印，标签内容写入 `mock-print.log`
- 无界面冒烟：`dotnet run --project src/AgentCb -- --smoke`（心跳→任务→称重→授权→回执→禁打→幂等）
- 真机切换：`ScaleProtocol` 改回 `sics_mt`、`MockPrint` 改回 `false` 即可
