@echo off
rem ============================================================
rem EDOP YHNY - DB incremental upgrade, 2026-12-01
rem
rem Target DB : edop_yhny  (backend port 84, frontend 8084)
rem Script    : upgrade_20261201_all.sql  (single entry, all-in-one)
rem Steps     : backup -^> apply -^> self check
rem
rem What this batch does:
rem   - mk_number_rule: add rules used by code but missing in DB
rem       mk          sale exchange / bill reverse
rem       wms         outbound red (red-letter reverse)
rem       hr          payroll batch
rem       safety      safety rule / check / learn task
rem       qms         supplier rectify
rem   - 4 read-only self check items
rem
rem PREREQUISITE: upgrade_20261124_all.sql applied before.
rem Idempotent: safe to re-run, second run inserts 0 rows.
rem No table structure change, no business data touched.
rem Usage: double-click, follow prompts. mysql client only.
rem Put this .bat together with upgrade_20261201_all.sql in same folder.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem NOTE: RESTART backend after upgrade (number rule cache).
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=upgrade_20261201_all.sql"
set "BAKFILE=backup_before_20261201.sql"
set "LOGFILE=upgrade_20261201_run.log"
set "SQLVER=SCRIPT_VERSION 20261201_YHNY_R5c"
set "EXPECTED_CHECKS=25"

rem ---- check SQL file ----
if not exist "%SQLFILE%" (
    echo [ERROR] SQL file "%SQLFILE%" not found.
    echo         Keep this .bat in the same folder as the .sql file.
    echo.
    pause
    exit /b 1
)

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
    echo.
    pause
    exit /b 1
)

rem ---- find mysqldump.exe for the safety backup ----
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
echo   EDOP YHNY  -  DB upgrade  2026-12-01
echo ============================================================
echo   mysql  : "%MYSQL_EXE%"
if defined DUMP_EXE (
    echo   dump   : "%DUMP_EXE%"
) else (
    echo   dump   : NOT FOUND - automatic backup will be skipped
)
echo   script : %SQLFILE%
echo   target : edop_yhny
echo ============================================================
echo.
echo   Steps this run:
echo     1) full backup  -^> %BAKFILE%
echo     2) apply        -^> %SQLFILE%  (idempotent)
echo     3) self check   -^> %EXPECTED_CHECKS% read-only items
echo.
echo   PREREQUISITE: upgrade_20261124_all.sql applied before.
echo   RESTART backend after this upgrade.
echo.

rem ---- input connection params (password typed, never stored) ----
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

set "DB_NAME=edop_yhny"

echo.
choice /C YN /M "Press Y to continue"
if errorlevel 2 (
    echo [INFO] Cancelled. Nothing was changed.
    echo.
    pause
    exit /b 0
)

rem ---------------- STEP 0: backup ----------------
if not defined DUMP_EXE goto skip_backup
echo.
echo [STEP 0/3] Backing up %DB_NAME% ...
"%DUMP_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 --single-transaction --routines --triggers --no-tablespaces %DB_NAME% > "%BAKFILE%"
if !errorlevel! neq 0 (
    echo [ERROR] Backup FAILED. Upgrade aborted, database NOT changed.
    echo         Check mysqldump, disk space and the password.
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

rem ---------------- STEP 1: upgrade ----------------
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

rem ---------------- STEP 2: self check ----------------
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
powershell -NoProfile -Command "$n = (Select-String -Path '%LOGFILE%' -Pattern 'PASS$').Count + (Select-String -Path '%LOGFILE%' -Pattern 'FAIL$').Count; if ($n -ne %EXPECTED_CHECKS%) { Write-Host '[WARN] Check count mismatch: expected %EXPECTED_CHECKS%, got' $n; Write-Host '       The SQL file here is probably an older copy.'; Write-Host '       Re-copy upgrade_20261201_all.sql from the release package, then re-run this bat.' }"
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
echo    3) frontend          : frontend\dist already new
echo    4) browser Ctrl+F5, verify:
echo       - MK   : number rule page shows sale exchange (XSH) and
echo                bill reverse (R)
echo       - MK   : sale exchange / bill reverse can be created,
echo                no "rule not found" error
echo       - WMS  : red-letter outbound uses HC prefix
echo       - HR   : payroll batch gets XCyyyyMM0001
echo       - SAFE : safety rule / check / learn task get AQ* numbers
echo       - QMS  : supplier rectify gets ZG number
echo       - WMS  : goods management / goods category / customer
echo                category / customer price menus appear under
echo                WMS and MK, goods tree + aux unit columns usable
echo       - MK   : marketing menu order aligned (contract under MK,
echo                sale billing under order execution)
echo       - PMS  : purchase menu order aligned (purchase contract,
echo                payment management, approval switch)
echo       - SYS  : SELECT * FROM sys_db_version shows R5b row
echo ============================================================
echo.
pause
