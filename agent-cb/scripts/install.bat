@echo off
chcp 65001 >nul
rem ============================================================
rem 安装脚本：创建开机自启快捷方式（方案 §9 交付物 / 任务要求 9）
rem 前提：先执行 dotnet publish（见 README-DEV.md 构建步骤），
rem       产物位于本脚本同级 publish\ 目录（含 AgentCb.exe 与 appsettings.json）。
rem ============================================================
setlocal
set EXE=%~dp0publish\AgentCb.exe

if not exist "%EXE%" (
    echo [错误] 未找到 %EXE%
    echo 请先执行: dotnet publish src\AgentCb\AgentCb.csproj -c Release -r win-x64 --self-contained
    echo 并把 appsettings.template.json 复制为 appsettings.json 填写现场参数。
    pause
    exit /b 1
)

if not exist "%~dp0publish\appsettings.json" (
    echo [提示] 未发现 appsettings.json，正在从模板复制，请编辑后重启 Agent。
    copy /y "%~dp0publish\appsettings.template.json" "%~dp0publish\appsettings.json" >nul
)

rem 快捷方式放入 shell:startup（用户启动目录）实现开机自启
powershell -NoProfile -Command ^
  "$ws = New-Object -ComObject WScript.Shell;" ^
  "$lnk = $ws.CreateShortcut([Environment]::GetFolderPath('Startup') + '\AgentCb.lnk');" ^
  "$lnk.TargetPath = '%EXE%';" ^
  "$lnk.WorkingDirectory = '%~dp0publish';" ^
  "$lnk.Save()"

if errorlevel 1 (
    echo [错误] 快捷方式创建失败。
    pause
    exit /b 1
)
echo [完成] 已创建开机自启快捷方式：shell:startup\AgentCb.lnk
echo 首次使用请先执行 start.bat 验证配置与设备连接。
pause
