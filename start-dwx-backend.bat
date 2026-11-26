@echo off
rem ============================================================
rem EDOP_DWX - Start backend ONLY (port 83)
rem Use this when the frontend (8083) is already running.
rem Double-click. A minimized window keeps the backend alive.
rem ============================================================
cd /d "%~dp0"

echo Starting backend (java -jar ruoyi-admin, port 83) ...
start "DWX-Backend" /min cmd /c "cd /d %~dp0ruoyi-admin && E:\Java\jdk-17.0.4\bin\java.exe -Xmx512m -jar target\edop-admin-dwx.jar 1> ..\logs\backend-run.log 2>&1"

echo.
echo Backend : http://localhost:83   (log: logs\backend-run.log)
echo A minimized window "DWX-Backend" is now running the service.
echo Keep it open. Closing it stops the backend.
echo.
pause
