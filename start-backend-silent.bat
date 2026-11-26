@echo off
rem Silent backend launcher (ASCII only, no pause) - used by scheduled task / direct run
rem Project: EDOP_YHNY (port 84, db RUOYI_YHNY). %~dp0 = this script's own folder.
cd /d "%~dp0"
java -jar ruoyi-admin\target\edop-admin-yhny.jar --server.port=84 >> logs\backend-start.out 2>&1
