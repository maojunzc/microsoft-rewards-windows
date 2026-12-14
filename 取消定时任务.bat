@echo off
setlocal enableextensions
cd /d "%~dp0"
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0schedule.ps1" -Remove
echo.
pause
