@echo off
rem ============================================================
rem EDOP YLSP - DB incremental upgrade, 2026-12-08 batch
rem
rem Target DB : edop_ylsp  (backend port 82, jar edop-ylsp-v10.jar)
rem Script    : upgrade_20261208_all.sql  (single entry, all-in-one)
rem Steps     : backup -> apply -> print self check
rem
rem This SQL contains the 2026-12-08 incremental (menu dedup + personal warehouse) incremental scripts
rem merged into one file, plus structure section [91] and
rem read-only self check [99]:
rem   [91]    sys_table_config (column resize persist backend)
rem   [92.1]  system menu regroup + setup guide / home config /
rem           license auth / recycle bin (2026-12-02)
rem   [92.2]  menu 4427 empty-dir route fix (2026-12-02)
rem   [92.3]  flow instance recycle bin tables (2026-12-03)
rem   [92.4]  seal multi-select seal_name widen (2026-12-07)
rem   [92.5]  certificate / vehicle insurance expiry remind
rem           with configurable cycle (2026-12-07)
rem   [92.6]  flow ledger front menu fix + flow_ledger.menu_id
rem           column idempotent rebuild (2026-12-07)
rem   [92.7]  BI decision support: 4 tables + metric dict +
rem           snapshot/check/alert jobs (2026-12-07)
rem   [92.8]  flow monitor batch delete menus (2026-12-07)
rem   [92.9]  contract menu route conflict fix (2026-12-07)
rem   [98]    sys_db_version registration
rem   [99]    18 read-only self check items (PASS/FAIL)
rem
rem PREREQUISITE: upgrade_20261207_all.sql must be applied first.
rem   It is kept in .\history\upgrade_20261207_all.sql.
rem Idempotent: safe to re-run, second run inserts 0 rows.
rem No DROP of business tables. Role grants insert-only (red line 4.1).
rem Usage: double-click, follow prompts. mysql client only.
rem Put this .bat together with upgrade_20261208_all.sql.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem NOTE: RESTART backend after upgrade (new tables/columns + menu cache),
rem       users must LOG OUT AND LOGIN AGAIN (role grants load at login).
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=upgrade_20261208_all.sql"
rem runtime artifacts go to .\backup so this folder keeps only bat + sql
if not exist "backup" mkdir "backup"
set "BAKFILE=backup\backup_before_20261208.sql"
set "LOGFILE=backup\upgrade_20261208_run.log"
set "SQLVER=SCRIPT_VERSION 20261208_YLSP_R1"
set "EXPECTED_CHECKS=12"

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
echo   EDOP YLSP  -  DB upgrade  2026-12-07
echo ============================================================
echo   mysql  : "%MYSQL_EXE%"
if defined DUMP_EXE (
    echo   dump   : "%DUMP_EXE%"
) else (
    echo   dump   : NOT FOUND - automatic backup will be skipped
)
echo   script : %SQLFILE%
echo   target : edop_ylsp
echo ============================================================
echo.
echo   Steps this run:
echo     1) full backup  -^> %BAKFILE%
echo     2) apply        -^> %SQLFILE%  (idempotent)
echo     3) self check   -^> %EXPECTED_CHECKS% read-only items
echo.
echo   PREREQUISITE: upgrade_20261207_all.sql applied before.
echo   (kept in .\history\upgrade_20261207_all.sql)
echo   RESTART backend after this upgrade.
echo   Users must log out and login again after upgrade.
echo.

rem ---- input connection params (password typed, never stored) ----
set "DB_USER=root"
set /p DB_USER=MySQL username, LOWERCASE [default root]:
if "%DB_USER%"=="" set "DB_USER=root"

set "DB_PASS="
set /p DB_PASS=MySQL password:
if "%DB_PASS%"=="" (
    echo [ERROR] Password required. Nothing was changed.
    echo.
    pause
    exit /b 1
)

set "DB_NAME=edop_ylsp"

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
"%DUMP_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 --single-transaction --routines --triggers --no-tablespaces --result-file="%BAKFILE%" %DB_NAME%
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
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 --batch %DB_NAME% < "%SQLFILE%" > "%LOGFILE%" 2>&1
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
rem version check reads the RUN LOG, so it proves what was really executed
set "RUNVER="
for /f "tokens=2" %%v in ('findstr /C:"SCRIPT_VERSION" "%LOGFILE%" 2^>nul') do set "RUNVER=%%v"
if not defined RUNVER (
    echo [WARN] No version marker in the run log.
    echo        The SQL that just ran is an OLD copy ^(no SCRIPT_VERSION^).
    echo        Re-copy %SQLFILE% ^(expected %SQLVER%^) and re-run.
) else (
    echo   SQL version : !RUNVER!
    if not "!RUNVER!"=="20261208_YLSP_R1" (
        echo [WARN] Version mismatch: expected 20261208_YLSP_R1, executed !RUNVER!
        echo        Re-copy %SQLFILE% from the release package.
    )
)
set "PASSCOUNT=0"
set "FAILCOUNT=0"
for /f %%c in ('powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern 'PASS$').Count"') do set "PASSCOUNT=%%c"
for /f %%c in ('powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern 'FAIL$').Count"') do set "FAILCOUNT=%%c"
echo   PASS count : !PASSCOUNT! / %EXPECTED_CHECKS%
echo   FAIL count : !FAILCOUNT!
echo ------------------------------------------------------------
echo   FAIL detail (empty means all good):
powershell -NoProfile -Command "Get-Content '%LOGFILE%' | Select-String -Pattern 'FAIL$'"
echo ------------------------------------------------------------
if not "!PASSCOUNT!"=="%EXPECTED_CHECKS%" (
    echo [WARN] Check count mismatch: expected %EXPECTED_CHECKS%, got !PASSCOUNT!.
    echo        The SQL file here is probably an older copy.
    echo        Re-copy %SQLFILE% from the release package, then re-run this bat.
)
powershell -NoProfile -Command "if (Select-String -Path '%LOGFILE%' -Pattern 'FAIL$' -Quiet) { exit 1 } else { exit 0 }"
if !errorlevel! neq 0 (
    echo [WARN] Some check items FAIL. Send %LOGFILE% back for review.
) else (
    if "!PASSCOUNT!"=="%EXPECTED_CHECKS%" (
        echo [OK] All %EXPECTED_CHECKS% check items PASS.
    ) else (
        echo [WARN] 0 FAIL but only !PASSCOUNT! checks ran - verify SQL version.
    )
)

echo.
echo [STEP 3/3] Done. Next steps:
echo    1) stop backend      : bin\stop.bat
echo    2) jar already new   : backend\edop-ylsp-v10.jar
echo    3) start backend     : bin\start.bat
echo       RESTART IS REQUIRED. New tables/columns and menu cache.
echo    4) frontend          : frontend\dist already new
echo    5) browser Ctrl+F5, LOG OUT AND LOGIN AGAIN, then verify:
echo       - SYS   : setup guide, home config, license auth page,
echo                 recycle bin, table column resize persist
echo       - OA    : seal multi-select on seal application
echo       - SAFETY: certificate / vehicle insurance expiry remind
echo       - FLOW  : instance recycle bin, ledger menu, monitor
echo                 batch delete
echo       - BI    : decision support metric dict / snapshot jobs
echo       - PMS/MK: purchase and sale contract pages open normally
echo ============================================================
echo.
pause
