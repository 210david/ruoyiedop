@echo off
chcp 65001 >nul
rem ============================================================
rem 启动脚本（方案 §9 交付物）：启动 AgentCb.exe（已运行则提示）
rem pause 防闪退（方案 §9）
rem ============================================================
setlocal
set EXE=%~dp0publish\AgentCb.exe

if not exist "%EXE%" (
    echo [错误] 未找到 %EXE%，请先执行 install.bat 前的 dotnet publish。
    pause
    exit /b 1
)

tasklist /fi "imagename eq AgentCb.exe" | findstr /i "AgentCb.exe" >nul
if not errorlevel 1 (
    echo [提示] AgentCb 已在运行，无需重复启动。
    pause
    exit /b 0
)

echo 正在启动 AgentCb...
start "" "%EXE%"
timeout /t 2 /nobreak >nul
tasklist /fi "imagename eq AgentCb.exe" | findstr /i "AgentCb.exe" >nul
if errorlevel 1 (
    echo [错误] 启动失败，请查看 publish\logs\ 下日志。
    pause
    exit /b 1
)
echo [完成] AgentCb 已启动（窗口最小化到托盘请双击托盘图标）。
pause
