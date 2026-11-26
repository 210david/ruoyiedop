@echo off
rem ============================================================
rem EDOP_DWX - Start backend (port 83) + frontend (port 8083)
rem Double-click this file. Two minimized windows will stay open
rem and keep the services running. Close them to stop services.
rem ============================================================
cd /d "%~dp0"

echo [1/2] Starting backend (java -jar ruoyi-admin, port 83) ...
start "DWX-Backend" /min cmd /c "cd /d %~dp0ruoyi-admin && E:\Java\jdk-17.0.4\bin\java.exe -Xmx512m -jar target\edop-admin-dwx.jar 1> ..\logs\backend-run.log 2>&1"

echo [2/2] Starting frontend (vite dev server, port 8083) ...
start "DWX-Frontend" /min cmd /c "cd /d %~dp0ruoyi-ui && npm run dev 1> vite-run.log 2>&1"

echo.
echo Backend  : http://localhost:83   (log: logs\backend-run.log)
echo Frontend : http://localhost:8083 (log: ruoyi-ui\vite-run.log)
echo.
echo Two minimized windows are now running the services.
echo Keep them open. Closing a window stops that service.
echo.
pause
