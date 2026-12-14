@echo off
rem EDOP one-click silent launcher: backend 8081 + PC frontend 81 + mobile H5 8099
rem Uses absolute paths so it works without user PATH (scheduled task / detached cmd).
set "JAVA_EXE=E:\Java\jdk-17.0.4\bin\java.exe"
set "NODE_DIR=C:\Users\Laptop\.box-agent\box-agent-runtime\runtimes\node\versions\node-v24.15.0-win-x64"
set "NPM_CMD=%NODE_DIR%\npm.cmd"
set "ROOT=E:\AIcode\EDOP\RuoYi\RuoYi-Vue3"
set "PATH=%NODE_DIR%;%PATH%"

start "edop-backend" /min cmd /c "cd /d %ROOT%\ruoyi-admin && %JAVA_EXE% -Xmx2048m -jar target\edop-admin-v13.jar 1>> backend-agent-run.log 2>&1"
start "edop-pc-frontend" /min cmd /c "cd /d %ROOT%\ruoyi-ui && %NPM_CMD% run dev 1>> frontend-agent-run.log 2>&1"
start "edop-mobile" /min cmd /c "cd /d %ROOT%\ruoyi-mobile && %NPM_CMD% run dev 1>> mobile-agent-run.log 2>&1"
echo [INFO] launched backend(8081) pc(81) mobile(8099)
