@echo off
rem Silent backend launcher (ASCII only, no pause) - used by scheduled task / direct run
rem DWX customized edition: backend port 83, DB RUOYI_DWX (do NOT point to E:\AIcode\EDOP\RuoYi\RuoYi-Vue3)
cd /d "%~dp0"
java -jar ruoyi-admin\target\edop-admin-dwx.jar >> logs\backend-start.out 2>&1
