@echo off
rem ============================================================
rem EDOP CFSP - DB incremental upgrade, 2026-12-18 (R5)
rem
rem Target DB : edop_cfsp
rem Script    : upgrade_20261218_all.sql (single entry, all-in-one)
rem Steps     : backup ^> apply ^> self check ^> record checksum
rem
rem Merge scope (time ordered):
rem   Section 1 : 2026-11-24 full chain  (Kingdee / OA flow / food batch /
rem               product design / home dashboard / leave flow / AI nav)
rem   Section 2 : 2026-12-01 number rules + approval switch init
rem   Section 3 : 2026-12-01 12 missing tables + 23 columns + dict/config
rem   Section 4 : 2026-12-01 self check + version record + 2 menu hotfix
rem   Section 5 : 2026-12-18 module switch: register pdm / bi, repair stale
rem               sys_module.root_menu_id (BI root is 9063031 since 11-08),
rem               backfill role/job module_key
rem
rem PREREQUISITE: none. The script is idempotent and can upgrade ANY
rem               historical version. Safe to re-run; second run is no-op.
rem               Clients that never ran the 2026-12-01 (R4) package: run
rem               this bat twice, the 2nd run only completes role grants.
rem Usage: double-click, follow prompts. mysql client only.
rem Put this .bat together with upgrade_20261218_all.sql in same folder.
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem NOTE: This release is DB-only. If jar/dist are replaced too, restart
rem       backend and press Ctrl+F5 in browser.
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=upgrade_20261218_all.sql"
set "LOGFILE=upgrade_20261218_run.log"
set "SQLVER=SCRIPT_VERSION 20261218_CFSP_R5"
set "DBVER=20261218_CFSP_R5"
set "EXPECTED_CHECKS=21"

if not exist "%SQLFILE%" (
    echo [ERROR] SQL file "%SQLFILE%" not found.
    echo         Keep this .bat in the same folder as the .sql file.
    echo.
    pause
    exit /b 1
)

rem --- integrity guard: detect truncated / corrupted SQL file ---
for %%f in ("%SQLFILE%") do set "SQLSIZE=%%~zf"
if !SQLSIZE! LSS 3000000 (
    echo [ERROR] SQL file looks too small: !SQLSIZE! bytes.
    echo         Expected about 3280518 bytes. The file is corrupted or incomplete.
    echo         Copy upgrade_20261218_all.sql again from the release package.
    echo.
    pause
    exit /b 1
)
powershell -NoProfile -Command "if (-not (Select-String -Path '%SQLFILE%' -Pattern 'EDOP CFSP' -Quiet -List)) { exit 1 }"
if !errorlevel! neq 0 (
    echo [ERROR] SQL file header is invalid: it does not contain 'EDOP CFSP'.
    echo         The file is corrupted. Copy it again from the release package.
    echo.
    pause
    exit /b 1
)
powershell -NoProfile -Command "if (-not (Select-String -Path '%SQLFILE%' -Pattern 'SCRIPT_VERSION 20261218_CFSP_R5' -Quiet -List)) { exit 1 }"
if !errorlevel! neq 0 (
    echo [ERROR] SQL file is NOT the 2026-12-18 R5 version.
    echo         Version marker 'SCRIPT_VERSION 20261218_CFSP_R5' not found.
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
echo   EDOP CFSP  -  DB upgrade  2026-12-18  (R5)
echo ============================================================
echo   mysql  : "%MYSQL_EXE%"
if defined DUMP_EXE (
    echo   dump   : "%DUMP_EXE%"
) else (
    echo   dump   : NOT FOUND - automatic backup will be skipped
)
echo   script : %SQLFILE%  ^(!SQLSIZE! bytes^)
echo   target : edop_cfsp
echo ============================================================
echo.
echo   Steps this run:
echo     0^) full backup  -^> sql\backup\backup_before_20261218_edop_cfsp.sql
echo     1^) apply        -^> %SQLFILE%  (idempotent, no prerequisite)
echo     2^) self check   -^> %EXPECTED_CHECKS% read-only items
echo     3^) version log  -^> write checksum into sys_db_version
echo.
echo   This release is DB-only (module switch pdm/bi).
echo   Restart backend only if jar/dist are replaced at the same time.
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

set "DB_NAME=edop_cfsp"

echo.
choice /C YN /M "Press Y to continue"
if errorlevel 2 (
    echo [INFO] Cancelled. Nothing was changed.
    echo.
    pause
    exit /b 0
)

if not exist "backup" mkdir "backup"
if not defined DUMP_EXE goto skip_backup
echo.
echo [STEP 0/3] Backing up %DB_NAME% ...
"%DUMP_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 --single-transaction --routines --triggers --no-tablespaces %DB_NAME% > "backup\backup_before_20261218_edop_cfsp.sql"
if !errorlevel! neq 0 (
    echo [ERROR] Backup FAILED. Upgrade aborted, database NOT changed.
    echo.
    pause
    exit /b 1
)
for %%f in ("backup\backup_before_20261218_edop_cfsp.sql") do echo [OK] Backup done: %%~nxf  (%%~zf bytes)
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
echo [STEP 3/3] Recording checksum into sys_db_version ...
set "MD5="
for /f "skip=1 tokens=*" %%h in ('certutil -hashfile "%SQLFILE%" MD5 2^>nul') do if not defined MD5 set "MD5=%%h"
if defined MD5 set "MD5=%MD5: =%"
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 -e "UPDATE %DB_NAME%.sys_db_version SET checksum='%MD5%' WHERE script_version='%DBVER%';" >nul 2>&1
echo [OK] Checksum: %MD5%

echo.
echo [STEP 4/4] Done. Next steps:
echo    1^) restart backend ONLY if jar/dist are replaced this round
echo       : bin\stop.bat  then  bin\start.bat
echo    2^) browser Ctrl+F5, verify:
echo       - SYS : System -^> Module Switch, cards for
echo               Product Design (pdm) and BI (bi) show as registered,
echo               switches can be toggled, no 'not registered' warning
echo       - SYS : module list total = number of rows in sys_module
echo       - SYS : toggling a module disables/restores its menus (cascade)
echo    3^) DB check:
echo       mysql -uroot -p -e "SELECT module_key,root_menu_id,status FROM edop_cfsp.sys_module WHERE module_key IN ('pdm','bi');"
echo ============================================================
echo.
pause
