@echo off
rem ============================================================
rem EDOP DWX - NEW DATABASE BASELINE INSTALL, 2026-12-01
rem
rem Target DB : edop_dwx  (create new, or reinstall empty)
rem Script    : baseline\edop_dwx_baseline_20261201.sql
rem Steps     : check -> apply -> print verify
rem
rem CONTENT: full table structure + triggers + routines +
rem   base data (menus/dicts/configs/roles/depts/posts/
rem   admin account/number rules/approval switches/version reg)
rem NOT INCLUDED: business documents (orders/stock/flows).
rem
rem FOR NEW ENVIRONMENTS ONLY.
rem DO NOT run against an existing production database:
rem mysqldump structure section contains DROP TABLE IF EXISTS.
rem
rem After baseline, run run_upgrade_20261201_dwx.bat to reach
rem the latest state (baseline already contains R8 state, so
rem the upgrade will be a no-op verify with 39 checks PASS).
rem Usage: double-click, follow prompts. mysql client only.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=baseline\edop_dwx_baseline_20261201.sql"
set "SQLVERNUM=BASELINE_20261201"
set "LOGFILE=backup\baseline_20261201_run.log"

if not exist "%SQLFILE%" (
    echo [ERROR] SQL file "%SQLFILE%" not found.
    echo         Keep folder layout: bat + baseline\ + upgrade sql.
    echo.
    pause
    exit /b 1
)

set "MYSQL_EXE="
where mysql >nul 2>nul && set "MYSQL_EXE=mysql"
if not defined MYSQL_EXE for %%p in (
    "D:\EDOP\mysql\bin\mysql.exe"
    "D:\EDOP\middleware\mysql\bin\mysql.exe"
    "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
    "C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe"
    "D:\mysql\bin\mysql.exe"
) do if exist "%%~p" set "MYSQL_EXE=%%~p"
if not defined MYSQL_EXE (
    echo [ERROR] mysql.exe not found.
    echo         Add the MySQL bin folder to PATH, or edit this script.
    echo.
    pause
    exit /b 1
)

echo ============================================================
echo   EDOP DWX  -  NEW DB BASELINE  2026-12-01
echo ============================================================
echo   mysql  : "%MYSQL_EXE%"
echo   script : %SQLFILE%
echo   target : edop_dwx  ^(will be created if missing^)
echo ============================================================
echo.
echo   WARNING: for NEW environments only.
echo   If target DB already exists with data, STOP now.
echo.
set "DB_USER=root"
set /p DB_USER=MySQL username [default root]:
if "%DB_USER%"=="" set "DB_USER=root"

set "DB_PASS="
set /p DB_PASS=MySQL password:
if "%DB_PASS%"=="" (
    echo [ERROR] Password required. Nothing was changed.
    echo.
    pause
    exit /b 1
)

set "DB_NAME=edop_dwx"

echo.
choice /C YN /M "Press Y to continue"
if errorlevel 2 (
    echo [INFO] Cancelled. Nothing was changed.
    echo.
    pause
    exit /b 0
)

rem ---------------- STEP 0: create database ----------------
echo.
echo [STEP 0/3] Creating database %DB_NAME% (utf8mb4) ...
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% -e "CREATE DATABASE IF NOT EXISTS %DB_NAME% DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;" 2>nul
if !errorlevel! neq 0 (
    echo [ERROR] Cannot create database. Check password and privileges.
    echo.
    pause
    exit /b 1
)
echo [OK] Database ready.

rem ---------------- STEP 1: apply baseline ----------------
echo.
echo [STEP 1/3] Applying %SQLFILE% ...
if not exist "backup" mkdir "backup"
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 %DB_NAME% < "%SQLFILE%" > "%LOGFILE%" 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Baseline apply reported errors.
    echo         Last lines of %LOGFILE%:
    echo ------------------------------------------------------------
    powershell -NoProfile -Command "if (Test-Path '%LOGFILE%') { Get-Content -Path '%LOGFILE%' -Tail 30 }"
    echo ------------------------------------------------------------
    echo.
    pause
    exit /b 1
)
echo [OK] Applied. Log: %LOGFILE%

rem ---------------- STEP 2: verify ----------------
echo.
echo [STEP 2/3] Verify:
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 --batch %DB_NAME% -e "SELECT CONCAT('  tables          = ', COUNT(*)) FROM information_schema.TABLES WHERE TABLE_SCHEMA='%DB_NAME%'; SELECT CONCAT('  sys_menu rows   = ', COUNT(*)) FROM sys_menu; SELECT CONCAT('  sys_dict_data   = ', COUNT(*)) FROM sys_dict_data; SELECT CONCAT('  mk_number_rule  = ', COUNT(*)) FROM mk_number_rule; SELECT CONCAT('  sys_db_version  = ', GROUP_CONCAT(script_name)) FROM sys_db_version;" 2>nul
if !errorlevel! neq 0 (
    echo [WARN] Verify query failed - check the log.
) else (
    echo [OK] Baseline installed. Expect tables near 515, menus near 1756.
)

echo.
echo [STEP 3/3] Next steps:
echo    1) run run_upgrade_20261201_dwx.bat  (verify state, 39 checks)
echo    2) start backend     : bin\start.bat
echo    3) frontend          : frontend\dist
echo    4) default login     : admin / admin123  ^(change it^)
echo ============================================================
echo.
pause
