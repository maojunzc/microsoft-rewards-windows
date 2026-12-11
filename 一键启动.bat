@echo off
setlocal enableextensions
cd /d "%~dp0"

set "NODE=%~dp0node\node.exe"
if not exist "%NODE%" set "NODE=node.exe"
set "PLAYWRIGHT_BROWSERS_PATH=%~dp0browsers"

echo ============================================================
echo  Microsoft Rewards Script - Windows launcher
echo  folder: %~dp0
echo ============================================================
echo.

"%NODE%" -e "process.exit(0)" >nul 2>&1
if errorlevel 1 (
    echo [error] Node.js 24+ not found.
    echo [error] Install Node.js first: https://nodejs.org/en/download
    echo [error] Or use the offline package from the Releases page, which ships its own Node runtime.
    pause
    exit /b 1
)

if not exist "%~dp0config.json" (
    copy /y "%~dp0config.example.json" "%~dp0config.json" >nul
    echo [setup] config.json created from config.example.json
)

if not exist "%~dp0.env" (
    copy /y "%~dp0env.example" "%~dp0.env" >nul
    echo [setup] .env created - please fill in ACCOUNT_1_EMAIL
    start "" notepad "%~dp0.env"
    echo [setup] save the file, then run this launcher again.
    pause
    exit /b 0
)

powershell -NoProfile -Command "if (-not (Select-String -Path '%~dp0.env' -Pattern '^ACCOUNT_[0-9]+_EMAIL=\s*\S' -Quiet)) { exit 1 }" >nul
if errorlevel 1 (
    echo [setup] no ACCOUNT_N_EMAIL filled in .env yet - opening it in Notepad
    start "" notepad "%~dp0.env"
    echo [setup] save the file, then run this launcher again.
    pause
    exit /b 0
)

if not exist "%~dp0node_modules\patchright\package.json" (
    echo [setup] installing npm dependencies, first run only, please wait ...
    if exist "%~dp0node\npm.cmd" (
        call "%~dp0node\npm.cmd" install --no-audit --no-fund
    ) else (
        call npm install --no-audit --no-fund
    )
    if errorlevel 1 (
        echo [error] npm install failed - check network or proxy settings
        pause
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
        pause
        exit /b 1
    )
)

if not exist "%~dp0dist\index.js" (
    echo [setup] compiling TypeScript ...
    "%NODE%" "%~dp0node_modules\typescript\bin\tsc" -p "%~dp0tsconfig.json"
    if errorlevel 1 (
        echo [error] compile failed
        pause
        exit /b 1
    )
    "%NODE%" "%~dp0scripts\main\copyAssets.js"
)

echo [run] starting Microsoft Rewards Script ...
echo.
"%NODE%" "%~dp0dist\index.js" %*
set "RC=%ERRORLEVEL%"
echo.
echo [done] exit code %RC%
echo [tip] edit config.json to change behaviour, then just run this launcher again (no rebuild needed).
echo [tip] run the update launcher to sync the latest version from GitHub.
echo [tip] your .env / config.json / sessions are never touched by an update.
pause
exit /b %RC%
