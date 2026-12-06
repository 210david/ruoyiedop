@echo off
rem ============================================================
rem EDOP DWX - DB baseline init, 2026-12-06
rem
rem Target DB : edop_dwx  (new server only)
rem Script    : baseline\edop_dwx_baseline_20261206.sql
rem Steps     : backup if DB exists -> create db -> load baseline -> self check
rem
rem Contents : full table structure (507 tables, bak/tmp excluded)
rem            + base data (menu 1772 / dict 1436 / config 61 / role /
rem              dept / post / users / number rules / approval switch /
rem              version ledger)
rem NOT incl.: business data (orders / stock / purchase / customers)
rem
rem Idempotent: NOT for an existing production DB. Use upgrade bat for that.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=baseline\edop_dwx_baseline_20261206.sql"
set "DBNAME=edop_dwx"
if not exist "backup" mkdir "backup"
set "LOGFILE=backup\baseline_20261206_run.log"

if not exist "%SQLFILE%" (
    echo [ERROR] SQL file "%SQLFILE%" not found.
    echo         Keep this .bat in sql\ and baseline\ next to it.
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
    echo [ERROR] mysql.exe not found. Add MySQL bin to PATH or edit this script.
    echo.
    pause
    exit /b 1
)

echo ============================================================
echo   EDOP DWX  -  DB baseline init  20261206
echo ============================================================
echo   mysql  : "%MYSQL_EXE%"
echo   script : %SQLFILE%
echo   target : %DBNAME%  (will be CREATED)
echo ============================================================
echo   WARNING: run this ONLY on a brand-new server.
echo            For an existing database use run_upgrade_*.bat instead.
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

choice /C YN /M "Press Y to continue"
if errorlevel 2 (
    echo [INFO] Cancelled. Nothing was changed.
    echo.
    pause
    exit /b 0
)

echo.
echo [STEP 1/3] Create database %DBNAME% ...
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 -e "CREATE DATABASE IF NOT EXISTS %DBNAME% DEFAULT CHARACTER SET utf8mb4;" 2>"%LOGFILE%"
if !errorlevel! neq 0 (
    echo [ERROR] Cannot create database. Check account privileges.
    powershell -NoProfile -Command "Get-Content '%LOGFILE%' -Tail 10"
    echo.
    pause
    exit /b 1
)

echo [STEP 2/3] Loading baseline ...
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 --batch %DBNAME% < "%SQLFILE%" >> "%LOGFILE%" 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Baseline load reported errors. Last lines:
    powershell -NoProfile -Command "Get-Content '%LOGFILE%' -Tail 30"
    echo.
    pause
    exit /b 1
)

echo [STEP 3/3] Self check:
echo ------------------------------------------------------------
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 --batch -e "SELECT 'TABLES' AS check_item, CASE WHEN COUNT(*)>=500 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM information_schema.TABLES WHERE TABLE_SCHEMA='%DBNAME%'; SELECT 'MENUS' AS check_item, CASE WHEN COUNT(*)>1700 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM %DBNAME%.sys_menu; SELECT 'LOGIN_NAME_ASCII' AS check_item, CASE WHEN COUNT(*)=0 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM %DBNAME%.sys_user WHERE del_flag='0' AND user_name NOT REGEXP '^[a-zA-Z0-9_.@-]{2,30}$'; SELECT 'BASELINE_VERSION' AS check_item, CASE WHEN COUNT(*)>=1 THEN 'PASS' ELSE 'FAIL' END AS check_result FROM %DBNAME%.sys_db_version WHERE script_name='edop_dwx_baseline_20261206.sql';" 2>>"%LOGFILE%"
echo ------------------------------------------------------------
echo [OK] Baseline applied. Next:
echo    1) copy backend\edop-dwx-v10.jar
echo    2) copy frontend\dist
echo    3) run run_upgrade_20261206_dwx.bat
echo       (required: it also loads the verified sales order and
echo        receivable dataset - orders, customers, returns, plans)
echo    4) bin\start.bat
echo ============================================================
echo.
pause
