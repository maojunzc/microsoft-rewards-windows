@echo off
setlocal enableextensions
cd /d "%~dp0"
chcp 65001 >nul

set "NODE=%~dp0node\node.exe"
if not exist "%NODE%" set "NODE=node.exe"
set "PLAYWRIGHT_BROWSERS_PATH=%~dp0browsers"

rem --unattended mode (used by scheduled task): no notepad, no key wait
set "UNATTENDED="
set "RUNARGS="
:parseargs
if "%~1"=="" goto argsdone
if /i "%~1"=="--unattended" (
    set "UNATTENDED=1"
) else (
    set "RUNARGS=%RUNARGS% %1"
)
shift
goto parseargs
:argsdone

echo ============================================================
echo  Microsoft Rewards Script v5 - Windows launcher
echo  folder: %~dp0
echo ============================================================
echo.

"%NODE%" -e "process.exit(0)" >nul 2>&1
if errorlevel 1 (
    echo [error] Node.js 24+ not found.
    echo [error] Install Node.js first: https://nodejs.org/en/download
    echo [error] Or use the offline package from the Releases page, which ships its own Node runtime.
    call :pm
    exit /b 1
)

if not exist "%~dp0config.json" (
    copy /y "%~dp0config.example.json" "%~dp0config.json" >nul
    echo [setup] config.json created from config.example.json
)

if not exist "%~dp0.env" (
    copy /y "%~dp0env.example" "%~dp0.env" >nul
    echo [setup] .env created - please fill in ACCOUNT_1_EMAIL
    if defined UNATTENDED (
        echo [error] no ACCOUNT_N_EMAIL in .env - scheduled run aborted
        exit /b 1
    )
    start "" notepad "%~dp0.env"
    echo [setup] save the file, then run this launcher again.
    call :pm
    exit /b 0
)

powershell -NoProfile -Command "if (-not (Select-String -Path '%~dp0.env' -Pattern '^ACCOUNT_[0-9]+_EMAIL=\s*\S' -Quiet)) { exit 1 }" >nul
if errorlevel 1 (
    echo [setup] no ACCOUNT_N_EMAIL filled in .env yet - opening it in Notepad
    if defined UNATTENDED (
        echo [error] no ACCOUNT_N_EMAIL in .env - scheduled run aborted
        exit /b 1
    )
    start "" notepad "%~dp0.env"
    echo [setup] save the file, then run this launcher again.
    call :pm
    exit /b 0
)

if not exist "%~dp0node_modules\patchright\package.json" (
    echo [setup] installing npm dependencies, first run only, please wait ...
    if exist "%~dp0node\npm.cmd" (
        call "%~dp0node\npm.cmd" ci --no-audit --no-fund
    ) else (
        call npm ci --no-audit --no-fund
    )
    if errorlevel 1 (
        echo [error] npm install failed - check network or proxy settings
        call :pm
        exit /b 1
    )
)

dir /b "%~dp0browsers\chromium-*" >nul 2>&1
if errorlevel 1 (
    echo [setup] downloading patched Chromium, about 150 MB, first run only ...
    if exist "%~dp0node\npx.cmd" (
        call "%~dp0node\npx.cmd" patchright install chromium
    ) else (
        call npx patchright install chromium
    )
    if errorlevel 1 (
        echo [error] browser download failed - check network or proxy settings
        call :pm
        exit /b 1
    )
)

rem dist 版本自检：旧版 dist 不识别 config.json 里的 // 注释，检测到就强制重编译
if exist "%~dp0dist\config\Load.js" (
    findstr /c:"parseJsonc" "%~dp0dist\config\Load.js" >nul 2>&1
    if errorlevel 1 (
        echo [setup] old dist detected, recompiling ...
        rmdir /s /q "%~dp0dist"
    )
)

if not exist "%~dp0dist\index.js" (
    echo [setup] compiling TypeScript ...
    "%NODE%" "%~dp0node_modules\typescript\bin\tsc" -p "%~dp0tsconfig.json"
    if errorlevel 1 (
        echo [error] compile failed
        call :pm
        exit /b 1
    )
    "%NODE%" "%~dp0scripts\main\copyAssets.js"
)

if exist "%~dp0dist\config\ConfigSync.js" (
    "%NODE%" "%~dp0dist\config\ConfigSync.js" sync --patch >nul 2>&1
)

echo [run] starting Microsoft Rewards Script ...
echo.
if not exist "%~dp0logs" mkdir "%~dp0logs"
"%NODE%" "%~dp0scripts\win\run.mjs"%RUNARGS%
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" (
    if not defined UNATTENDED timeout /t 3 /nobreak >nul
    exit /b 0
)
echo.
echo [warn] run did not fully complete - window stays open so you can read the summary.
if not defined UNATTENDED pause >nul
exit /b %RC%

:pm
if not defined UNATTENDED pause
goto :eof
