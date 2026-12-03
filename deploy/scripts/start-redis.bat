@echo off
title EDOP - Start Redis
REM ============================================================
REM Start Redis service
REM Path: D:\EDOP\scripts\start-redis.bat
REM ============================================================

cd /d "%~dp0"
call env.bat

echo %INFO% Starting Redis...

REM Check directory
if not exist "%REDIS_HOME%\redis-server.exe" (
    echo %ERR% Redis not found: %REDIS_HOME%\redis-server.exe
    echo %INFO% Please extract Redis to %REDIS_HOME%
    pause
    exit /b 1
)

REM Create data and log directories
if not exist "%REDIS_HOME%\data" mkdir "%REDIS_HOME%\data"
if not exist "%REDIS_HOME%\logs" mkdir "%REDIS_HOME%\logs"

REM Check if port already in use, and verify the process is really redis-server.exe
set "REDIS_PID="
for /f "tokens=5" %%a in ('netstat -ano ^| findstr ":%REDIS_PORT% " ^| findstr LISTENING') do set "REDIS_PID=%%a"
if not defined REDIS_PID goto start_redis

REM Port occupied - confirm whether it is really redis-server.exe
tasklist /fi "PID eq %REDIS_PID%" | findstr /i "redis-server.exe" >nul 2>&1
if errorlevel 1 (
    echo %ERR% Port %REDIS_PORT% is occupied by another process, PID: %REDIS_PID%
    echo %INFO% Please resolve the port conflict before starting Redis
    pause
    exit /b 1
)
echo %WARN% Redis is already running, Port: %REDIS_PORT%
exit /b 0

:start_redis

REM Start Redis (background)
cd /d "%REDIS_HOME%"
start "EDOP-Redis" /min redis-server.exe redis.windows.conf

REM Wait for startup
timeout /t 2 /nobreak >nul

REM Verify startup
netstat -ano | findstr ":%REDIS_PORT% " | findstr LISTENING >nul 2>&1
if %errorlevel% equ 0 (
    echo %OK% Redis started! Port: %REDIS_PORT%
) else (
    echo %ERR% Redis startup failed, check log: %REDIS_HOME%\logs\redis.log
    pause
    exit /b 1
)

echo %INFO% Data dir: %REDIS_HOME%\data
echo %INFO% Log file: %REDIS_HOME%\logs\redis.log
