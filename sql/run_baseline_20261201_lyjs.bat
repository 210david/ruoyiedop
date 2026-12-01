@echo off
rem ============================================================
rem EDOP JSLY - DB baseline initialization, 2026-12-01
rem
rem Target DB : edop_jsly   (created by this script if missing)
rem Script    : baseline\edop_jsly_baseline_20261201.sql
rem Steps     : confirm -^> create db -^> apply baseline -^> self check
rem
rem Content   : table structure + indexes + triggers + routines
rem             + base data (menu / dict / config / role / dept /
rem               post / number rules / approval switch)
rem             NO business data (orders, customers, stock, price...)
rem
rem WARNING   : baseline contains DROP TABLE IF EXISTS.
rem             Run it ONLY on a brand-new / empty database.
rem             Existing production DB must use run_upgrade_*.bat instead.
rem
rem ASCII-only prompts to avoid codepage issues on server.
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=baseline/edop_jsly_baseline_20261201.sql"
set "LOGFILE=baseline_20261201_run.log"
set "EXPECTED_CHECKS=6"
set "DB_NAME=edop_jsly"

if not exist "%SQLFILE%" (
    echo [ERROR] SQL file "%SQLFILE%" not found.
    echo         Keep the baseline folder next to this .bat file.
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
echo   EDOP JSLY  -  DB baseline  2026-12-01
echo ============================================================
echo   mysql  : "%MYSQL_EXE%"
echo   script : %SQLFILE%
echo   target : %DB_NAME%   (created if missing)
echo ============================================================
echo.
echo   WARNING: this is for a NEW / EMPTY database only.
echo            Existing tables with the same name will be DROPPED.
echo            For an existing database use the upgrade package.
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

echo.
choice /C YN /M "Press Y to continue"
if errorlevel 2 (
    echo [INFO] Cancelled. Nothing was changed.
    echo.
    pause
    exit /b 0
)

echo.
echo [STEP 0/3] Checking database "%DB_NAME%" ...
for /f "delims=" %%c in ('""%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% -N -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='%DB_NAME%'" 2^>nul') do set "TBLCOUNT=%%c"
if not defined TBLCOUNT set "TBLCOUNT=0"
echo   existing tables : !TBLCOUNT!
if not "!TBLCOUNT!"=="0" (
    echo.
    echo   [WARN] database is NOT empty. Baseline will drop and recreate tables.
    set /p CONFIRM2=Type YES to continue:
    if /i not "!CONFIRM2!"=="YES" (
        echo [ABORT] Cancelled by user. Nothing was changed.
        echo.
        pause
        exit /b 1
    )
)

echo.
echo [STEP 1/3] Creating database if missing and applying baseline ...
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 -e "CREATE DATABASE IF NOT EXISTS %DB_NAME% DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;" > "%LOGFILE%" 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] CREATE DATABASE failed. See %LOGFILE%
    echo.
    pause
    exit /b 1
)
echo   apply : %SQLFILE%  (please wait, about 1-3 minutes)
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 %DB_NAME% -e "source %SQLFILE%" >> "%LOGFILE%" 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Baseline execution reported errors.
    echo         Last lines of %LOGFILE%:
    echo ------------------------------------------------------------
    powershell -NoProfile -Command "Get-Content -Path '%LOGFILE%' -Tail 30"
    echo ------------------------------------------------------------
    echo.
    pause
    exit /b 1
)
echo [OK] Baseline applied. Log: %LOGFILE%

echo.
echo [STEP 2/3] Self check results:
echo ------------------------------------------------------------
echo   PASS count :
powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern 'PASS$').Count"
echo   FAIL count :
powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern 'FAIL$').Count"
echo ------------------------------------------------------------
echo   FAIL detail (empty means all good):
powershell -NoProfile -Command "Get-Content '%LOGFILE%' | Select-String -Pattern 'FAIL$'"
echo ------------------------------------------------------------
powershell -NoProfile -Command "$n = (Select-String -Path '%LOGFILE%' -Pattern 'PASS$').Count + (Select-String -Path '%LOGFILE%' -Pattern 'FAIL$').Count; if ($n -ne %EXPECTED_CHECKS%) { Write-Host '[WARN] Check count mismatch: expected %EXPECTED_CHECKS%, got' $n }"
powershell -NoProfile -Command "if (Select-String -Path '%LOGFILE%' -Pattern 'FAIL$' -Quiet) { exit 1 } else { exit 0 }"
if !errorlevel! neq 0 (
    echo [WARN] Some check items FAIL. Send %LOGFILE% back for review.
) else (
    echo [OK] All check items PASS.
)

echo.
echo [STEP 3/3] Done. Next steps:
echo    1) run upgrade script : run_upgrade_20261201_lyjs.bat
echo    2) start backend      : bin\start.bat
echo    3) deploy frontend    : copy dist to frontend\dist
echo    4) browse and login, verify menu and business modules
echo ============================================================
echo.
pause
