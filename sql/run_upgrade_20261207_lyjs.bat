@echo off
rem ============================================================
rem EDOP JSLY - DB incremental upgrade, 2026-12-07
rem
rem Target DB : edop_jsly
rem Script    : upgrade_20261207_all.sql  (single entry, all-in-one)
rem Steps     : backup -> apply -> self check
rem
rem What this batch does (all idempotent, safe to re-run):
rem   - [91]-[98C] carried from 20261201_R11 (number rules, menus,
rem       21 tables / 36 columns, full menu sync, params, approval
rem       switches, menu display fix, 1203-1207 patch, ledger menus)
rem   - [98D] seal multi-select: widen seal_name to varchar(1000),
rem       sync flow_form field length
rem   - [98E] safety cert / vehicle insurance expiry remind configs
rem       + register remind scan quartz jobs (08:00 daily)
rem   - [98F] BI metric threshold alert: bi_metric_alert table
rem       + snapshot / reconcile / alert quartz jobs
rem   - [98G] PJM settlement / warranty columns on pjm_project,
rem       receipt_type on pjm_payment, remind config + job
rem   - [98H] PJM button permission menus (29) + role grants, fix non-admin 403
rem   - [98I] marketing customer type dict (mk_customer_type), fix raw value 1/2/3
rem   - 36 read-only self check items
rem
rem PREREQUISITE: upgrade_20261201_all.sql (R11) already applied.
rem R2: adds PJM button permission repair (29 menus + role grants) on top of R1.
rem R3: adds missing marketing customer type dict (mk_customer_type).
rem Idempotent: safe to re-run, second run inserts 0 rows / skips DDL.
rem Business data is never modified.
rem Usage: double-click, follow prompts. mysql client only.
rem Put this .bat together with upgrade_20261207_all.sql in same folder.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem NOTE: RESTART backend after upgrade (job / config caches).
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=upgrade_20261207_all.sql"
set "BAKFILE=backup\backup_before_20261207.sql"
set "LOGFILE=upgrade_20261207_run.log"
set "SQLVER=SCRIPT_VERSION 20261207_LYJS_R3"
set "EXPECTED_CHECKS=36"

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
echo   EDOP JSLY  -  DB upgrade  2026-12-07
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
echo   PREREQUISITE: 20261201 upgrade package (R11) applied before.
echo   R2: + PJM button permission repair (29 menus + role grants, non-admin 403 fix).
echo   RESTART backend after this upgrade. Users need to RE-LOGIN for new perms.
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
echo       RESTART IS REQUIRED. Job and config caches are refreshed.
echo    3) frontend          : replace frontend\dist with this package dist
echo    4) browser Ctrl+F5, verify:
echo       - PJM perms        : non-admin 403 fix on payment/worklog/milestone etc
echo                            (non-admin users must RE-LOGIN first to load new perms)
echo       - OA seal apply    : multi-select seals saved and joined by a dot char
echo       - Safety / OA      : cert and vehicle insurance remind config pages
echo       - BI               : metric alert list and snapshot jobs registered
echo       - PJM              : project settlement / warranty fields editable,
echo                            payment receipt type selectable
echo ============================================================
echo.
pause
