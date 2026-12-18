@echo off
rem ============================================================
rem EDOP CFSP - NEW ENVIRONMENT BASELINE, 2026-12-01
rem
rem Target DB : edop_cfsp  (created by this script if missing)
rem Script    : baseline\edop_cfsp_baseline_20261201.sql
rem Content   : full table structure + base config data
rem             (menu / dict / config / role / dept / post /
rem              number rule / approval switch)
rem             business data excluded
rem
rem USE CASE : brand new server / new database ONLY.
rem            Do NOT run on an existing production database.
rem
rem For an existing database use: run_upgrade_20261201_cfsp.bat
rem NOTE: ASCII-only prompts to avoid codepage issues on server.
rem ============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "SQLFILE=baseline\edop_cfsp_baseline_20261201.sql"
set "LOGFILE=baseline_20261201_run.log"
set "EXPECTED_CHECKS=10"

if not exist "%SQLFILE%" (
    echo [ERROR] SQL file "%SQLFILE%" not found.
    echo         Keep this .bat in the sql folder with the baseline subfolder.
    echo.
    pause
    exit /b 1
)

for %%f in ("%SQLFILE%") do set "SQLSIZE=%%~zf"
if !SQLSIZE! LSS 1000000 (
    echo [ERROR] SQL file looks too small: !SQLSIZE! bytes.
    echo         The file is corrupted or incomplete. Copy it again.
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
echo   EDOP CFSP  -  NEW DB BASELINE  2026-12-01
echo ============================================================
echo   mysql  : "%MYSQL_EXE%"
echo   script : %SQLFILE%  ^(!SQLSIZE! bytes^)
echo   target : edop_cfsp
echo ============================================================
echo.
echo   WARNING: this is for a NEW EMPTY database only.
echo            Existing database will be rejected by the check below.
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
echo [STEP 0/3] Checking target database ...
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% -N -e "SELECT COUNT(*) FROM information_schema.tables WHERE TABLE_SCHEMA='%DB_NAME%';" > "check_db.tmp" 2>nul
set "TBL_CNT="
for /f "tokens=*" %%c in (check_db.tmp) do set "TBL_CNT=%%c"
del /q check_db.tmp >nul 2>&1
if not defined TBL_CNT (
    echo [INFO] Database %DB_NAME% does not exist. It will be created.
) else (
    if not "%TBL_CNT%"=="0" (
        echo [ABORT] Database %DB_NAME% already has %TBL_CNT% tables.
        echo         Baseline is for NEW environments only.
        echo         Use run_upgrade_20261201_cfsp.bat instead.
        echo.
        pause
        exit /b 1
    )
)

choice /C YN /M "Press Y to create/init database %DB_NAME%"
if errorlevel 2 (
    echo [INFO] Cancelled. Nothing was changed.
    echo.
    pause
    exit /b 0
)

echo.
echo [STEP 1/3] Creating database %DB_NAME% ...
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% -e "CREATE DATABASE IF NOT EXISTS %DB_NAME% DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"
if !errorlevel! neq 0 (
    echo [ERROR] CREATE DATABASE failed.
    echo.
    pause
    exit /b 1
)

echo.
echo [STEP 2/3] Applying baseline (may take 1-3 minutes) ...
"%MYSQL_EXE%" -u%DB_USER% -p%DB_PASS% --default-character-set=utf8mb4 %DB_NAME% < "%SQLFILE%" > "%LOGFILE%" 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Baseline failed. Last lines of %LOGFILE%:
    echo ------------------------------------------------------------
    powershell -NoProfile -Command "if (Test-Path '%LOGFILE%') { Get-Content -Path '%LOGFILE%' -Tail 30 }"
    echo ------------------------------------------------------------
    echo Drop database %DB_NAME% before retrying.
    echo.
    pause
    exit /b 1
)
echo [OK] Baseline applied. Log: %LOGFILE%

echo.
echo [STEP 3/3] Self check results:
echo ------------------------------------------------------------
echo   PASS count :
powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern 'PASS$').Count"
echo   FAIL count :
powershell -NoProfile -Command "(Select-String -Path '%LOGFILE%' -Pattern 'FAIL$').Count"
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
echo Next steps:
echo    1^) edit backend\config\application-druid.yml -^> database edop_cfsp
echo    2^) start backend : bin\start.bat
echo    3^) browser login : admin / admin123 (change password at once)
echo ============================================================
echo.
pause
