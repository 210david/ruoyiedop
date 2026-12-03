# 任务清单：2026-12-01 DWX 生产打包

> 每个任务完成后立即标记 completed；执行顺序即编号顺序。

## [x] T1 复核收录脚本
- 逐一读取 spec.md 3.1 中 45 个脚本，确认：无 `USE `、无 `DROP TABLE` 业务表、语句均幂等；标出需要改造的语句（尤其 `pms_dict_unify_pay_settle_20261129.sql` 的列互换）。
- 产出：改造点清单（脚本名 + 行号 + 处理方式）。

## [x] T2 生成合并 SQL
- 生成 `d:\EDOP_QY\EDOP_DWX\sql\upgrade_20261201_all.sql`：
  - 头注释（目标库 edop_dwx、前置 11-24 基线、幂等声明、禁裸 `&`、整段 ASCII 之外的中文注释允许）；
  - [01]~[45] 分段，去掉 `USE`；
  - [90] 手写补丁段（spec 3.2 的 10 项）；
  - [99] 自检段（PASS/FAIL）。
- 校验：文件内 `USE ` 出现次数为 0；`DROP TABLE` 仅允许出现在备份表/临时表。

## [x] T3 双跑验证
- `D:\EDOP\mysql\bin\mysql.exe -uroot -pZBrj@2026 --default-character-set=utf8mb4 dwx_verify < upgrade_20261201_all.sql` 执行两遍。
- 要求：两遍 exit=0；第二遍日志无 `ERROR 10xx`；自检 FAIL=0。
- 与 `RUOYI_DWX` 比对：关键表列集合、菜单 907161/907150/907151/9062210/907100/907110/907130/907133 的 parent_id/order_num/component/visible。
- 失败则回到 T2 修正后重跑。

## [x] T4 生成升级脚本
- 生成 `sql\run_upgrade_20261201_dwx.bat`（复制 11-24 模板改造）：
  - 变量：`SQLFILE=upgrade_20261201_all.sql`、`BAKFILE=backup_before_20261201.sql`、`LOGFILE=upgrade_20261201_run.log`；
  - 流程：找 mysql/mysqldump → 备份 → 执行 → PASS/FAIL 统计 → 提示重启后端；
  - 全程 ASCII 提示文本。

## [x] T5 后端打包
- `E:\DevTools\maven\bin\mvn.cmd -B clean package -DskipTests`（cwd `d:\EDOP_QY\EDOP_DWX`），日志 `build-backend-20261201.log`。
- 校验 `ruoyi-admin\target\edop-admin-dwx.jar` 存在且时间戳为本次。
- 备份 `D:\EDOP\DWX\backend\edop-dwx-v10.jar` → `.old_20261201`，拷贝新 jar 覆盖。

## [x] T6 前端打包
- `ruoyi-ui` 下 `npm run build:prod`（vite build），日志 `build-frontend-20261201.log`。
- 校验 `ruoyi-ui\dist\index.html` 时间戳为本次。
- 备份 `D:\EDOP\DWX\frontend\dist` → `dist_old_20261201`，再整体覆盖为最新 dist。

## [x] T7 同步 SQL 与升级脚本
- 拷贝 `upgrade_20261201_all.sql`、`run_upgrade_20261201_dwx.bat` 到 `D:\EDOP\DWX\sql\`。
- 复核生产目录内无 `USE `、无本批次遗漏脚本。

## [x] T8 更新部署说明并汇报
- 在 `D:\EDOP\DWX\部署说明.md` 追加「2026-12-01 升级」章节：本次功能点、升级步骤（运行 bat → 重启后端 → Ctrl+F5）、自检项、回滚方式。
- 汇报产物路径、大小、时间戳、SQL 自检结果、验证结论。

## 验收标准
1. `upgrade_20261201_all.sql` 在基线库连跑两遍零错误、自检全 PASS。
2. 生产目录 jar / dist / sql / bat 时间戳为 2026-12-01，文件名符合 start.bat 引用。
3. 部署说明含本次升级章节与回滚说明。
