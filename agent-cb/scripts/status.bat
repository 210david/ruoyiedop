@echo off
chcp 65001 >nul
rem ============================================================
rem 状态脚本（方案 §9 交付物）：进程用 tasklist 判活；
rem 网络用 netstat -ano | findstr ":PORT " 判连接，不依赖 curl（方案 §9）。
rem SERVER_PORT 请按 publish\appsettings.json 中 ServerBaseUrl 的端口修改。
rem ============================================================
setlocal
rem === 现场按 appsettings.json 修改以下两处 ===
set SERVER_PORT=8080
set PRINTER_PORT=9100

echo ---- 进程状态 ----
tasklist /fi "imagename eq AgentCb.exe" | findstr /i "AgentCb.exe" >nul && (
    echo 进程: AgentCb.exe 运行中
) || (
    echo 进程: AgentCb.exe 未运行
)

echo ---- 服务端连接(端口 %SERVER_PORT%) ----
netstat -ano | findstr ":%SERVER_PORT% " >nul && (
    echo 服务端: 检测到与端口 %SERVER_PORT% 的连接（在线或曾在线）
) || (
    echo 服务端: 未检测到与端口 %SERVER_PORT% 的连接（可能离线，请核对 ServerBaseUrl/网络）
)

echo ---- 打印机连接(端口 %PRINTER_PORT%) ----
netstat -ano | findstr ":%PRINTER_PORT% " >nul && (
    echo 打印机: 检测到与端口 %PRINTER_PORT% 的连接
) || (
    echo 打印机: 未检测到与端口 %PRINTER_PORT% 的连接（打印任务会排队重试）
)

echo.
echo 详细状态请查看 publish\logs\agent-YYYYMMDD.log；UI 状态栏同时显示在线/离线与离线队列卷数。
pause
