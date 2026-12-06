@echo off
rem ============================================================
rem EDOP DWX - DB incremental upgrade, 2026-12-06 batch
rem
rem Target DB : edop_dwx  (backend port 83, frontend 8083)
rem Script    : upgrade_20261206_all.sql  (single entry, all-in-one)
rem Steps     : backup -> apply -> print self check
rem
rem Contents:
rem   [10] verified sales order + AR data sync (13 tables,
rem        REPLACE INTO keyed by primary key)
rem        tables: mk_customer, mk_order, mk_order_item,
rem        mk_order_audit_log, mk_order_return, mk_order_return_item,
rem        mk_payment_plan, mk_payment_record, mk_shipment,
rem        mk_shipment_detail, mk_customer_price, mk_customer_price_log,
rem        mk_price_policy
rem        Data source: dev DB verified dataset 2026-12-06
rem        (46-customer historical AR import corrections +
rem        merged-cell customer fixes + orphan return item cleanup)
rem        Totals after sync: receivable 2909344.30 / return 108800.85 /
rem        received 1502927.57 / outstanding 1297615.88, 17 active returns
rem        NOTE: rows that exist ONLY on production (new business created
rem        here after 2026-12-05) are NOT deleted by this script.
rem   [11] hygiene: soft-void order items of deleted orders
rem   [99] read-only self check (10 items)
rem   [30] version registration
rem
rem PREREQUISITE: baseline_20261205 applied (or upgrade_20261205 R2 done).
rem Idempotent: safe to re-run, second run changes nothing.
rem No DROP of business tables.
rem Usage: double-click, follow prompts. mysql client only.
rem Put this .bat together with upgrade_20261206_all.sql.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem NOTE: RESTART backend after upgrade.
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=upgrade_20261206_all.sql"
rem runtime artifacts go to .\backup so this folder keeps only bat + sql
if not exist "backup" mkdir "backup"
set "BAKFILE=backup\backup_before_20261206.sql"
set "LOGFILE=backup\upgrade_20261206_run.log"
set "SQLVER=SCRIPT_VERSION 20261206_R1"
set "SQLVERNUM=20261206_R1"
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
echo   EDOP DWX  -  DB upgrade  2026-12-06
echo ============================================================
echo   mysql  : "%MYSQL_EXE%"
if defined DUMP_EXE (
    echo   dump   : "%DUMP_EXE%"
) else (
    echo   dump   : NOT FOUND - automatic backup will be skipped
)
echo   script : %SQLFILE%
echo   target : edop_dwx
echo ============================================================
echo.
echo   Steps this run:
echo     1) full backup  -^> %BAKFILE%
echo     2) apply        -^> %SQLFILE%  (idempotent)
echo     3) self check   -\^> 12 read-only items
echo.
echo   PREREQUISITE: baseline_20261205 applied before.
echo   WARNING: this batch syncs the VERIFIED sales order and
echo            receivable data from the dev database (2026-12-06).
echo            Rows synced by primary key; production-only new
echo            business rows are preserved.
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

set "DB_NAME=edop_dwx"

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

rem ---- register applied version into sys_db_version (real MD5) ----
set "SQLMD5="
for /f "skip=1 delims=" %%m in ('certutil -hashfile "%SQLFILE%" MD5 2^>nul') do (
    if not defined SQLMD5 set "SQLMD5=%%m"
)
set "SQLMD5=!SQLMD5: =!"
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 %DB_NAME% -e "INSERT INTO sys_db_version (script_name, script_version, checksum, applied_at, applied_by, remark) VALUES ('%SQLFILE%', '%SQLVERNUM%', '!SQLMD5!', NOW(), '%DB_USER%', 'applied by run_upgrade bat') ON DUPLICATE KEY UPDATE script_version=VALUES(script_version), checksum=VALUES(checksum), applied_at=VALUES(applied_at), applied_by=VALUES(applied_by);" >nul 2>&1
if !errorlevel! equ 0 (
    echo [OK] Version registered: sys_db_version ^(!SQLVERNUM!, md5=!SQLMD5!^)
) else (
    echo [WARN] sys_db_version registration failed ^(table missing?^) - upgrade itself OK.
)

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
    if not "!RUNVER!"=="%SQLVERNUM%" (
        echo [WARN] Version mismatch: expected %SQLVERNUM%, executed !RUNVER!
        echo        Re-copy %SQLFILE% from the release package.
    )
)
set "PASSCOUNT=0"
set "FAILCOUNT=0"
for /f %%c in ('powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern '^[0-9]+ [a-z_0-9]+\tPASS$').Count"') do set "PASSCOUNT=%%c"
for /f %%c in ('powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern '^[0-9]+ [a-z_0-9]+\tFAIL$').Count"') do set "FAILCOUNT=%%c"
echo   PASS count : !PASSCOUNT! / %EXPECTED_CHECKS%
echo   FAIL count : !FAILCOUNT!
echo ------------------------------------------------------------
echo   FAIL detail (empty means all good):
powershell -NoProfile -Command "Get-Content '%LOGFILE%' | Select-String -Pattern '^[0-9]+ [a-z_0-9]+\tFAIL$'"
echo ------------------------------------------------------------
if not "!PASSCOUNT!"=="%EXPECTED_CHECKS%" (
    echo [WARN] Check count mismatch: expected %EXPECTED_CHECKS%, got !PASSCOUNT!.
    echo        The SQL file here is probably an older copy.
    echo        Re-copy %SQLFILE% from the release package, then re-run this bat.
)
powershell -NoProfile -Command "if (Select-String -Path '%LOGFILE%' -Pattern '^[0-9]+ [a-z_0-9]+\tFAIL$' -Quiet) { exit 1 } else { exit 0 }"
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
echo    2) jar already new   : backend\edop-dwx-v10.jar
echo    3) start backend     : bin\start.bat
echo       RESTART IS REQUIRED.
echo    4) frontend          : frontend\dist already new
echo    5) browser Ctrl+F5, verify:
echo       - Sales order list   : 51 orders, latest historical import
echo                              orders show status "shipped" (4)
echo       - Receivable summary : outstanding total = 1297615.88
echo                              (receivable 2909344.30, return 108800.85,
echo                               received 1502927.57)
echo       - Return list        : 17 active return orders
echo       - Payment mgmt       : paid records match plans
echo       - Customer list      : full customer archive loaded
echo       - Login flow         : first login after switching account
echo                              shows menus correctly (no empty menu)
echo ============================================================
echo.
pause
