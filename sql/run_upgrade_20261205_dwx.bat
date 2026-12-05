@echo off
rem ============================================================
rem EDOP DWX - DB incremental upgrade, 2026-12-05 batch
rem
rem Target DB : edop_dwx  (backend port 83, frontend 8083)
rem Script    : upgrade_20261205_all.sql  (single entry, all-in-one)
rem Steps     : backup -> apply -> print self check
rem
rem Contents:
rem   [01] new table flow_recycle_bin   (process instance recycle bin)
rem   [02] new table sys_user_guide_done (setup guide completion)
rem   [10] menu groups: org-user / sys-config (flatten -> grouped)
rem   [11] new function menus (setup guide, home config, license,
rem        recycle bin, seal ledger) 12 items
rem   [12] menu regrouping 16 items
rem   [13] role grants for the new menus
rem   [20] material type dict 6 -> 4 (raw / finished / additive / package)
rem   [21] material type data remap (semantic, not ordinal shift)
rem   [22] new system config keys (home config / setup guide)
rem   [40] login name cleanup: Chinese account renamed to pinyin
rem        (Li Peisong -> lipeisong)
rem   [41] goods category batch delete : delete perm grant fallback
rem   [99] read-only self check items (13 items)
rem
rem PREREQUISITE: baseline_20261201 applied.
rem Idempotent: safe to re-run, second run inserts 0 rows.
rem No DROP of business tables.
rem Usage: double-click, follow prompts. mysql client only.
rem Put this .bat together with upgrade_20261205_all.sql.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem NOTE: RESTART backend after upgrade (new jar + menu cache).
rem NOTE: system.license.data is NOT shipped; import license separately.
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=upgrade_20261205_all.sql"
rem runtime artifacts go to .\backup so this folder keeps only bat + sql
if not exist "backup" mkdir "backup"
set "BAKFILE=backup\backup_before_20261205.sql"
set "LOGFILE=backup\upgrade_20261205_run.log"
set "SQLVER=SCRIPT_VERSION 20261205_R2"
set "SQLVERNUM=20261205_R2"
set "EXPECTED_CHECKS=13"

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
echo   EDOP DWX  -  DB upgrade  2026-12-01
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
echo     3) self check   -^> 13 read-only items
echo.
echo   PREREQUISITE: baseline_20261201 applied before.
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
for /f %%c in ('powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern '^[A-Z0-9_]+\tPASS$').Count"') do set "PASSCOUNT=%%c"
for /f %%c in ('powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern '^[A-Z0-9_]+\tFAIL$').Count"') do set "FAILCOUNT=%%c"
echo   PASS count : !PASSCOUNT! / %EXPECTED_CHECKS%
echo   FAIL count : !FAILCOUNT!
echo ------------------------------------------------------------
echo   FAIL detail (empty means all good):
powershell -NoProfile -Command "Get-Content '%LOGFILE%' | Select-String -Pattern '^[A-Z0-9_]+\tFAIL$'"
echo ------------------------------------------------------------
if not "!PASSCOUNT!"=="%EXPECTED_CHECKS%" (
    echo [WARN] Check count mismatch: expected %EXPECTED_CHECKS%, got !PASSCOUNT!.
    echo        The SQL file here is probably an older copy.
    echo        Re-copy %SQLFILE% from the release package, then re-run this bat.
)
powershell -NoProfile -Command "if (Select-String -Path '%LOGFILE%' -Pattern '^[A-Z0-9_]+\tFAIL$' -Quiet) { exit 1 } else { exit 0 }"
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
echo       RESTART IS REQUIRED. New tables + menu cache.
echo    4) frontend          : frontend\dist already new
echo    5) browser Ctrl+F5, verify:
echo       - Login page  : brick-red brand panel, logo "DianWeiXian",
echo                       title "YiTanHaoJiang / ShuZhiXianDa"
echo       - System menu : two new groups
echo                       "Org and User Mgmt" / "System Settings"
echo       - System Settings contains: setup guide, home config,
echo                       system license, data recycle bin
echo       - Data recycle bin menu shows a trash-can icon
echo       - WMS material : type tabs = 4
echo                       raw / finished / additive / package
echo       - User mgmt: login name "Li Peisong" row now shows lipeisong
echo       - WMS goods category: multi-select + Batch Delete button works
echo       - Import license file if the system shows unauthorized
echo ============================================================
echo.
