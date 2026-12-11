@echo off
setlocal
cd /d "%~dp0"

echo ============================================================
echo  Microsoft Rewards Script - update from GitHub
echo  repo: maojunzc/microsoft-rewards-windows
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0update.ps1" %*
set "RC=%ERRORLEVEL%"

echo.
echo [done] exit code %RC%
echo [tip] .env / config.json / sessions are kept after an update.
pause
exit /b %RC%
