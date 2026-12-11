@echo off
setlocal
cd /d "%~dp0"

echo ============================================================
echo  Microsoft Rewards - IPv6 / network diagnostics
echo  Use this when https://rewards.bing.com/earn hangs or stays blank
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0network-check.ps1" %*
set "RC=%ERRORLEVEL%"

echo.
echo [done] exit code %RC%
echo [tip] run "network-check.bat -Revert" to restore Windows IPv6 priority.
pause
exit /b %RC%
