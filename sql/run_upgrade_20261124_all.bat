@echo off
rem ============================================================
rem Run merged incremental upgrade SQL: 2026-11-24 package
rem Scope (8 segments, dependency-ordered):
rem   1) Baseline structure: Kingdee integration + HR certificate nullable
rem      + system menu sync + sys_dept extended columns
rem   2) OA module + flow engine: 28 tables + dicts + menus + flow config + engine data
rem   3) Food batch / PDM / home workbench: 35 tables + columns + indexes + dicts + menus
rem   4) Flow ledger build + charset adaptive + seal form simplify
rem   5) Leave flow table + integration binding to sys_user + WMS material cost price
rem   6) OA ledger field slimming (vehicle dept / driver no / insurance 3 cols / required rules)
rem   7) AI nav intent: table + 116 seeds
rem Date: 2026-11-24
rem Usage: double-click, follow prompts. Uses mysql client only.
rem Put this .bat together with the .sql in the same folder.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem NOTE: Idempotent. Verified 3 consecutive runs with zero errors.
rem       Run the merged script ONLY. Do not run split sql files
rem       from the repo for these dates.
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=upgrade_20261124_all.sql"

if not exist "%SQLFILE%" (
    echo [ERROR] SQL file "%SQLFILE%" not found. Keep this .bat in the sql folder.
    pause
    exit /b 1
)

rem ---- backup reminder: take a mysqldump BEFORE continuing ----
echo [WARN] Backup before upgrade is strongly recommended.
echo        Example:
echo        mysqldump -uroot -p --no-tablespaces --default-character-set=utf8mb4 RUOYI_YDDF ^> backup_before_20261124.sql
echo.

rem ---- find mysql.exe: PATH first, then known install paths ----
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
    echo         Add the MySQL bin folder to PATH, or edit this script
    echo         and write the full path into the search list above.
    pause
    exit /b 1
)
echo [INFO] mysql: "%MYSQL_EXE%"

rem ---- input connection params (password typed interactively, never stored) ----
set "DB_USER=root"
set /p DB_USER=MySQL username [default root]: 
if "%DB_USER%"=="" set "DB_USER=root"
set "DB_PASS="
set /p DB_PASS=MySQL password: 
set "DB_NAME=RUOYI_YDDF"
set /p DB_NAME=Database name [default RUOYI_YDDF]: 
if "%DB_NAME%"=="" set "DB_NAME=RUOYI_YDDF"

echo.
echo [INFO] Will run "%SQLFILE%" on database [%DB_NAME%]
echo [INFO] Scope: 8 segments, full chain 2026-11-14 .. 2026-11-24
echo [INFO] Idempotent: re-running has no side effect (verified).
choice /C YN /M "Press Y to execute"
if errorlevel 2 (
    echo [INFO] Cancelled.
    pause
    exit /b 0
)

echo.
echo [INFO] Running SQL ...
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 %DB_NAME% < "%SQLFILE%"
if errorlevel 1 (
    echo [ERROR] SQL execution reported errors. Review output above.
    pause
    exit /b 1
)

echo.
echo [INFO] Done. The script already prints self-check results at the end:
echo        - key tables present (expect 1 each)
echo        - key columns (cost_price/owner_dept_id/user_id/leader_id = 1,
echo          driver_no/insured_amount = 0 because they were dropped by design)
echo        - seal form 17: has_seal_type=0, has_seal_name=1
echo        - ai_nav_intent_rows = 116
echo        - kingdee_config_cnt = 5
echo        - duplicate rows = none
echo.
echo [INFO] Next: restart backend (new tables/columns need metadata reload),
echo        then Ctrl+F5 in browser.
echo.
pause
