@echo off
chcp 65001 >nul
rem ============================================================
rem 停止脚本（方案 §9 交付物）：先请求正常退出，超时强杀
rem pause 防闪退（方案 §9）
rem ============================================================
setlocal

tasklist /fi "imagename eq AgentCb.exe" | findstr /i "AgentCb.exe" >nul
if errorlevel 1 (
    echo [提示] AgentCb 未在运行。
    pause
    exit /b 0
)

echo 正在请求 AgentCb 退出...
taskkill /im AgentCb.exe >nul 2>&1
timeout /t 5 /nobreak >nul

tasklist /fi "imagename eq AgentCb.exe" | findstr /i "AgentCb.exe" >nul
if not errorlevel 1 (
    echo [提示] 5 秒内未退出，强制结束（离线队列已有文件落盘，数据安全）。
    taskkill /f /im AgentCb.exe >nul 2>&1
)

tasklist /fi "imagename eq AgentCb.exe" | findstr /i "AgentCb.exe" >nul
if errorlevel 1 (
    echo [完成] AgentCb 已停止。
) else (
    echo [错误] 停止失败，请手工处理。
)
pause
