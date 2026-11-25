@echo off
chcp 65001 >nul 2>&1
rem clean stale login response from previous run
del "%~dp0login_resp.json" 2>nul

echo === 登录获取Token ===
curl -s -X POST http://localhost:8081/login -H "Content-Type: application/json" -d "{\"username\":\"admin\",\"password\":\"admin123\"}" > %~dp0login_resp.json
for /f "delims=" %%i in ('powershell -Command "(Get-Content %~dp0login_resp.json | ConvertFrom-Json).token"') do set TOKEN=%%i

echo === 查询培训计划类型字典 ===
curl -s "http://localhost:8081/system/dict/data/type/safety_training_plan_type" -H "Authorization: Bearer %TOKEN%"
echo.

del %~dp0login_resp.json 2>nul
