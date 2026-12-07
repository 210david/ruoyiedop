@echo off
rem ============================================================
rem EDOP JSLY - DB incremental upgrade, 2026-12-01
rem
rem Target DB : edop_jsly
rem Script    : upgrade_20261201_all.sql  (single entry, all-in-one)
rem Steps     : backup -^> apply -^> self check
rem
rem What this batch does:
rem   - mk_number_rule: add rules used by code but missing in DB
rem       (see header of the SQL file for the full missing list)
rem   - sys_menu: add 25 missing menus + admin grants
rem   - table structure: create 21 missing tables, add 36 missing columns
rem       (all idempotent; existing data is not touched)
rem   - menu full sync: backup then rebuild sys_menu / sys_role_menu
rem       from the dev library (fix wrong / outdated menus)
rem   - sys_config: add missing business params
rem       (wms.stock.allowNegative - negative stock policy)
rem   - sys_approval_switch: seed 15 approval switches (mk 8 + pms 7)
rem   - menu display fix: unhide hidden parents, drop duplicate / empty
rem       wrapper menus, resolve duplicated route paths
rem   - 22 read-only self check items
rem
rem PREREQUISITE: previous upgrade package applied (2026-11-24 baseline).
rem Idempotent: safe to re-run, second run inserts 0 rows / skips DDL.
rem Business data is never modified.
rem Usage: double-click, follow prompts. mysql client only.
rem Put this .bat together with upgrade_20261201_all.sql in same folder.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem NOTE: RESTART backend after upgrade (number rule cache).
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=upgrade_20261201_all.sql"
set "BAKFILE=backup\backup_before_20261201.sql"
set "LOGFILE=upgrade_20261201_run.log"
set "SQLVER=SCRIPT_VERSION 20261201_LYJS_R11"
set "EXPECTED_CHECKS=26"

if not exist "%SQLFILE%" (
    echo [ERROR] SQL file "%SQLFILE%" not found.
    echo         Keep this .bat in the same folder as the .sql file.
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

set "DUMP_EXE="
where mysqldump >nul 2>nul && set "DUMP_EXE=mysqldump"
if not defined DUMP_EXE for %%p in (
    "D:\EDOP\mysql\bin\mysqldump.exe"
    "D:\EDOP\middleware\mysql\bin\mysqldump.exe"
    "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqldump.exe"
    "C:\Program Files\MySQL\MySQL Server 8.4\bin\mysqldump.exe"
    "D:\mysql\bin\mysqldump.exe"
) do if exist "%%~p" set "DUMP_EXE=%%~p"

echo ============================================================
echo   EDOP JSLY  -  DB upgrade  2026-12-01
echo ============================================================
echo   mysql  : "%MYSQL_EXE%"
if defined DUMP_EXE (
    echo   dump   : "%DUMP_EXE%"
) else (
    echo   dump   : NOT FOUND - automatic backup will be skipped
)
echo   script : %SQLFILE%
echo   target : edop_jsly
echo ============================================================
echo.
echo   Steps this run:
echo     1) full backup  -^> %BAKFILE%
echo     2) apply        -^> %SQLFILE%  (idempotent)
echo     3) self check   -^> %EXPECTED_CHECKS% read-only items
echo.
echo   PREREQUISITE: previous upgrade package applied before.
echo   RESTART backend after this upgrade.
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

set "DB_NAME=edop_jsly"

echo.
choice /C YN /M "Press Y to continue"
if errorlevel 2 (
    echo [INFO] Cancelled. Nothing was changed.
    echo.
    pause
    exit /b 0
)

if not defined DUMP_EXE goto skip_backup
if not exist backup mkdir backup
echo.
echo [STEP 0/3] Backing up %DB_NAME% ...
"%DUMP_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 --single-transaction --routines --triggers --no-tablespaces %DB_NAME% > "%BAKFILE%"
if !errorlevel! neq 0 (
    echo [ERROR] Backup FAILED. Upgrade aborted, database NOT changed.
    echo.
    pause
    exit /b 1
)
for %%f in ("%BAKFILE%") do echo [OK] Backup done: %%~nxf  (%%~zf bytes)
goto run_upgrade

:skip_backup
echo.
echo [WARN] mysqldump not found, automatic backup skipped.
set /p GOON=Already backed up manually? (Y/N):
if /i not "%GOON%"=="Y" (
    echo [ABORT] Cancelled by user. Nothing was changed.
    echo.
    pause
    exit /b 1
)

:run_upgrade
echo.
echo [STEP 1/3] Applying %SQLFILE% ...
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 %DB_NAME% < "%SQLFILE%" > "%LOGFILE%" 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] SQL execution reported errors.
    echo         Last lines of %LOGFILE%:
    echo ------------------------------------------------------------
    powershell -NoProfile -Command "if (Test-Path '%LOGFILE%') { Get-Content -Path '%LOGFILE%' -Tail 30 }"
    echo ------------------------------------------------------------
    echo The script is idempotent: fix the cause, then re-run this bat.
    echo.
    pause
    exit /b 1
)
echo [OK] Applied. Log: %LOGFILE%

echo.
echo [STEP 2/3] Self check results:
echo ------------------------------------------------------------
powershell -NoProfile -Command "$v = Select-String -Path '%LOGFILE%' -Pattern '%SQLVER%' -Quiet; if ($v) { '  SQL version : %SQLVER%' } else { '  [WARN] SQL version mismatch - the SQL file here may be an older copy.' }"
echo   PASS count :
powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern 'PASS$').Count"
echo   FAIL count :
powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern 'FAIL$').Count"
echo ------------------------------------------------------------
echo   FAIL detail (empty means all good):
powershell -NoProfile -Command "Get-Content '%LOGFILE%' | Select-String -Pattern 'FAIL$'"
echo ------------------------------------------------------------
powershell -NoProfile -Command "$n = (Select-String -Path '%LOGFILE%' -Pattern 'PASS$').Count + (Select-String -Path '%LOGFILE%' -Pattern 'FAIL$').Count; if ($n -ne %EXPECTED_CHECKS%) { Write-Host '[WARN] Check count mismatch: expected %EXPECTED_CHECKS%, got' $n; Write-Host '       The SQL file here is probably an older copy.' }"
powershell -NoProfile -Command "if (Select-String -Path '%LOGFILE%' -Pattern 'FAIL$' -Quiet) { exit 1 } else { exit 0 }"
if !errorlevel! neq 0 (
    echo [WARN] Some check items FAIL. Send %LOGFILE% back for review.
) else (
    echo [OK] All check items PASS.
)

echo.
echo [STEP 3/3] Done. Next steps:
echo    1) stop backend      : bin\stop.bat
echo    2) start backend     : bin\start.bat
echo       RESTART IS REQUIRED. Number rule cache is refreshed.
echo    3) frontend          : replace frontend\dist with this package dist
echo    4) browser Ctrl+F5, verify:
echo       - MK   : sale exchange (XSH) / bill reverse (R) rules exist and save ok
echo       - WMS  : red-letter outbound uses HC prefix
echo       - HR   : payroll batch gets XCyyyyMM001
echo       - PMS  : scattered purchase consumption gets HY number
echo ============================================================
echo.
pause
